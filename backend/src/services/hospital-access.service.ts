import type { PipelineStage } from 'mongoose'
import { Types } from 'mongoose'
import { getObjectIdString } from '@alias/utils/objectid'
import { AdminProfile, AdminRolePolicy, DoctorProfile, Hospital, PatientProfile } from '@alias/models'
import { AdminRole } from '@alias/models/adminprofile.model'
import { HospitalStatus } from '@alias/models/hospital.model'
import { UserType } from '@alias/validators'
import type { PreloadedAdminAccessSnapshot } from '@alias/types/auth-user'

type Principal = { profile_id?: unknown; user_type?: UserType | string }
export type HospitalAccess =
  | { allowed: false }
  | { allowed: true; hospitalId?: string; adminSnapshot?: PreloadedAdminAccessSnapshot }

export const activeHospitalFilter = {
  status: HospitalStatus.ACTIVE,
  accepting_assignments: { $ne: false },
  lifecycle_state: { $in: ['STABLE', null] as const },
}

export type HospitalAccessLookupDoc = {
  _id?: Types.ObjectId | string
  hospital_id?: Types.ObjectId | string | null
  admin_role?: string
  has_active_hospital?: boolean
  hospital?: { _id: Types.ObjectId | string; code?: unknown; status?: unknown } | null
  policy?: unknown
}

/**
 * Aggregation stages that append a `hospitalAccess` array to a `User` pipeline
 * using the exact same live membership and hospital-lifecycle rules as
 * `resolveHospitalAccess`. Never caches across requests.
 */
export function buildHospitalAccessLookupStages(
  userType: UserType | string,
  profileIdField = '_safe_profile_id',
): PipelineStage[] {
  if (userType === UserType.ADMIN) {
    return [
      {
        $lookup: {
          from: AdminProfile.collection.name,
          localField: profileIdField,
          foreignField: '_id',
          pipeline: [
            { $project: { _id: 1, hospital_id: 1, admin_role: 1 } },
            {
              $addFields: {
                _safe_hospital_id: {
                  $cond: [{ $eq: [{ $type: '$hospital_id' }, 'objectId'] }, '$hospital_id', null],
                },
              },
            },
            {
              $lookup: {
                from: Hospital.collection.name,
                localField: '_safe_hospital_id',
                foreignField: '_id',
                pipeline: [{ $match: activeHospitalFilter }, { $project: { _id: 1, code: 1, status: 1 } }],
                as: 'active',
              },
            },
            {
              $lookup: {
                from: AdminRolePolicy.collection.name,
                localField: 'admin_role',
                foreignField: 'role_key',
                as: 'policy',
              },
            },
            {
              $project: {
                _id: 1,
                hospital_id: 1,
                admin_role: 1,
                has_active_hospital: { $gt: [{ $size: '$active' }, 0] },
                hospital: { $arrayElemAt: ['$active', 0] },
                policy: { $arrayElemAt: ['$policy', 0] },
              },
            },
          ],
          as: 'hospitalAccess',
        },
      },
    ]
  }

  const model = userType === UserType.DOCTOR
    ? DoctorProfile
    : userType === UserType.PATIENT
      ? PatientProfile
      : null
  if (!model) return []

  return [
    {
      $lookup: {
        from: model.collection.name,
        localField: profileIdField,
        foreignField: '_id',
        pipeline: [
          { $match: { $expr: { $eq: [{ $type: '$hospital_id' }, 'objectId'] } } },
          { $project: { _id: 0, hospital_id: 1 } },
          {
            $lookup: {
              from: Hospital.collection.name,
              localField: 'hospital_id',
              foreignField: '_id',
              pipeline: [{ $match: activeHospitalFilter }, { $project: { _id: 1 } }],
              as: 'active',
            },
          },
          { $match: { 'active.0': { $exists: true } } },
          { $project: { hospital_id: 1 } },
        ],
        as: 'hospitalAccess',
      },
    },
  ]
}

export function interpretHospitalAccessLookup(
  userType: UserType | string,
  docs?: HospitalAccessLookupDoc[],
): HospitalAccess {
  const profile = docs?.[0]
  if (!profile) return { allowed: false }

  if (userType === UserType.ADMIN) {
    const adminSnapshot: PreloadedAdminAccessSnapshot | undefined = profile._id
      ? {
          profile: {
            _id: profile._id,
            admin_role: profile.admin_role,
            hospital_id: profile.hospital_id,
          },
          hospital: profile.hospital ?? null,
          policy: profile.policy,
        }
      : undefined
    if (!profile.hospital_id) {
      const role = profile.admin_role
      return role === AdminRole.APP_ADMIN || role === AdminRole.AUDITOR
        ? { allowed: true, adminSnapshot }
        : { allowed: false }
    }
    return profile.has_active_hospital
      ? { allowed: true, hospitalId: String(profile.hospital_id), adminSnapshot }
      : { allowed: false }
  }

  return profile.hospital_id
    ? { allowed: true, hospitalId: String(profile.hospital_id) }
    : { allowed: false }
}

/** Read the current membership and usable hospital in one round trip for clinical users. */
export async function resolveHospitalAccess(user: Principal): Promise<HospitalAccess> {
  if (!user.profile_id) return { allowed: false }

  if (user.user_type === UserType.ADMIN) {
    const profile = await AdminProfile.findById(user.profile_id).select('hospital_id admin_role').lean()
    if (!profile) return { allowed: false }
    if (!profile.hospital_id) {
      const role = profile.admin_role
      return { allowed: role === AdminRole.APP_ADMIN || role === AdminRole.AUDITOR }
    }
    return await Hospital.exists({ _id: profile.hospital_id, ...activeHospitalFilter })
      ? { allowed: true, hospitalId: String(profile.hospital_id) }
      : { allowed: false }
  }

  const model = user.user_type === UserType.DOCTOR ? DoctorProfile
    : user.user_type === UserType.PATIENT ? PatientProfile : null
  const id = getObjectIdString(user.profile_id)
  if (!model || !id || !Types.ObjectId.isValid(id)) return { allowed: false }

  // Aggregations do not cast identifiers. Reject malformed or missing membership
  // before the join so an array of hospital IDs cannot match an arbitrary tenant.
  const [profile] = await model.aggregate<{ hospital_id: Types.ObjectId }>([
    { $match: { _id: new Types.ObjectId(id), $expr: { $eq: [{ $type: '$hospital_id' }, 'objectId'] } } },
    { $project: { _id: 0, hospital_id: 1 } },
    { $lookup: {
      from: Hospital.collection.name,
      localField: 'hospital_id',
      foreignField: '_id',
      pipeline: [{ $match: activeHospitalFilter }, { $project: { _id: 1 } }],
      as: 'active',
    } },
    { $match: { 'active.0': { $exists: true } } },
    { $project: { hospital_id: 1 } },
  ])
  return profile ? { allowed: true, hospitalId: String(profile.hospital_id) } : { allowed: false }
}

export async function hasActiveHospitalAccess(user: Principal): Promise<boolean> {
  return (await resolveHospitalAccess(user)).allowed
}

/** Global administrator access alone never authorizes clinical disclosure. */
export async function hasActiveClinicalHospitalAccess(user: Principal): Promise<boolean> {
  const access = await resolveHospitalAccess(user)
  return access.allowed && Boolean(access.hospitalId)
}
