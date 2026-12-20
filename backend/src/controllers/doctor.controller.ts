import { formatLocalizedTemplate, getServerCopy } from '@alias/services/presentation-copy.service'
import { Request, Response } from 'express'
import { ApiError, ApiResponse, asyncHandler, getSafeInrTargetRange } from '@alias/utils'
import { StatusCodes } from 'http-status-codes'
import { AuditLog, DoctorProfile, Notification, PatientProfile, User } from '@alias/models'
import { AuditAction } from '@alias/models/auditlog.model'
import { NotificationPriority, NotificationType } from '@alias/models/notification.model'
import { UserType } from '@alias/validators'
import { normalizeIndianPrimaryPhoneNumber } from '@alias/validators/phone.validator'
import type {
  CreatePatientInput,
  EditPatientDosageInput,
  MarkNotificationReadInput,
  NotificationsQueryInput,
  PatientReportsQueryInput,
  ReassignPatientInput,
  UpdateInstructionsInput,
  UpdateNextReviewInput,
  UpdateProfileInput,
  UpdateReportInput
} from '@alias/validators/doctor.validator'
import mongoose from 'mongoose'
import { parseStrictDateOnly } from '@alias/utils/dateOnly'
import { FileValidationError, isLegacyFileReferenceEligible } from '@alias/utils/fileUpload'
import { FileAssetPurpose } from '@alias/models/fileasset.model'
import { compensateFileAsset, resolveAssetDownloadUrl, resolveAssetDownloadUrls, retireReplacedFileAsset, uploadTrackedFile } from '@alias/services/fileasset.service'
import logger, { sanitizeLogText } from '@alias/utils/logger'
import { getObjectIdString } from '@alias/utils/objectid'
import { publishClinicalNotificationToUser, registerUserNotificationStream } from '@alias/services/realtime-notification.service'
import * as notificationService from '@alias/services/notification.service'
import {
  DoctorChangeType,
  createDoctorUpdateNotification
} from '@alias/services/doctor-update-notification.service'
import { generateTemporaryPassword } from '@alias/services/password.service'
import {
  acquireDoctorAssignmentGuard,
  acquireDoctorAssignmentGuards,
  stampDoctorProfileFence,
  terminalizePatientAssignment,
} from '@alias/services/doctor-assignment.service'
import { createNotificationStreamTicket } from '@alias/services/notification-stream-ticket.service'
import { resolveStreamUserOrThrow } from '@alias/services/notification-stream-auth.service'
import { hasActiveClinicalHospitalAccess } from '@alias/services/hospital-access.service'
import { snapshotUserAuditScope } from '@alias/services/audit-scope.service'
import { MalwareScanError } from '@alias/services/malware-scan.service'
import { isFeatureEnabled } from '@alias/services/config.service'
import { enqueueNotificationPush } from '@alias/services/notification-delivery.service'
import type { AuthUserSnapshot } from '@alias/types/auth-user'
import { attentionWindow, buildDoctorAttention, buildDoseHistory } from '@alias/services/doctor-attention.service'

const normalizeLoginId = (value: string) => value.trim()

const INTERNAL_OPERATIONAL_FIELDS = [
  'security_version',
  'doctor_operation_lock',
  'doctor_operation_fence',
  'assigned_doctor_fence',
  'file_operation_leases',
  'file_purge',
] as const

const stripInternalFields = <T extends Record<string, any> | null | undefined>(doc: T): T => {
  if (!doc || typeof doc !== 'object') return doc
  const plain = typeof doc.toObject === 'function' ? doc.toObject() : { ...doc }
  for (const field of INTERNAL_OPERATIONAL_FIELDS) {
    delete plain[field]
  }
  return plain
}

const setNoStore = (res: Response) => {
  res.setHeader('Cache-Control', 'no-store')
}

const ensurePatientActive = (patient: { account_status?: string }) => {
  if (patient.account_status && patient.account_status !== 'Active') {
    throw new ApiError(
      StatusCodes.CONFLICT,
      `Cannot update patient because account status is ${patient.account_status}`,
    )
  }
}

async function resolveAssetDownloadUrlResilient(
  params: Parameters<typeof resolveAssetDownloadUrl>[0],
  context: { route: string; resourceId?: string },
): Promise<string | null> {
  try {
    return await resolveAssetDownloadUrl(params)
  } catch (error) {
    if (error instanceof ApiError && error.statusCode === StatusCodes.NOT_FOUND) {
      logger.warn('file_asset.missing_degraded_to_null', {
        route: context.route,
        resource_id: context.resourceId,
        file_asset_id: params.fileAssetId ? String(params.fileAssetId) : undefined,
      })
      return null
    }
    throw error
  }
}

async function recordDoctorAudit(input: {
  req: Request
  actor: { _id: unknown; user_type?: string; profile_id?: unknown }
  action: AuditAction
  description: string
  resourceType: string
  resourceId: string
  resourceHospitalId?: unknown
  success?: boolean
  errorMessage?: string
  metadata?: Record<string, unknown>
}) {
  try {
    const scope = await snapshotUserAuditScope(input.actor)
    const resolvedHospitalId = getObjectIdString(input.resourceHospitalId)
    await AuditLog.create({
      user_id: getObjectIdString(input.actor._id) ?? String(input.actor._id),
      scope_version: scope.scope_version,
      event_hospital_id: resolvedHospitalId ?? scope.event_hospital_id,
      resource_hospital_id: resolvedHospitalId ?? scope.resource_hospital_id,
      actor_hospital_id: scope.actor_hospital_id,
      actor_role: scope.actor_role,
      user_type: input.actor.user_type ?? UserType.DOCTOR,
      action: input.action,
      description: input.description,
      resource_type: input.resourceType,
      resource_id: input.resourceId,
      success: input.success ?? true,
      ...(input.errorMessage ? { error_message: input.errorMessage } : {}),
      ip_address: input.req.ip || input.req.socket?.remoteAddress,
      user_agent: input.req.headers['user-agent'],
      ...(input.metadata ? { metadata: input.metadata } : {}),
    })
  } catch (auditError) {
    logger.error('doctor_portal.audit_log_failed', {
      action: input.action,
      resource_type: input.resourceType,
      resource_id: input.resourceId,
      error: sanitizeLogText(auditError),
    })
  }
}

const getDoctorOwnershipIds = (doctor: { _id: unknown; profile_id?: unknown }): string[] => {
  const ids = new Set<string>()
  const userId = getObjectIdString(doctor._id)
  const profileId = getObjectIdString(doctor.profile_id)
  if (userId) ids.add(userId)
  if (profileId) ids.add(profileId)
  return Array.from(ids)
}

const isDoctorOwnerOfPatient = (patient: { assigned_doctor_id?: unknown }, doctor: { _id: unknown; profile_id?: unknown }): boolean => {
  const assignedDoctorId = getObjectIdString(patient.assigned_doctor_id)
  if (!assignedDoctorId) return false
  const validDoctorIds = new Set(getDoctorOwnershipIds(doctor))
  return validDoctorIds.has(assignedDoctorId)
}

const getDoctorHospitalId = async (doctor: { profile_id?: unknown; hospital_id?: string }) => {
  if (doctor.hospital_id) return doctor.hospital_id
  const profile = await DoctorProfile.findById(doctor.profile_id).select('hospital_id').lean()
  return profile?.hospital_id ? String(profile.hospital_id) : undefined
}

const getRequiredDoctorHospitalId = async (doctor: { profile_id?: unknown }) => {
  const hospitalId = await getDoctorHospitalId(doctor)
  if (!hospitalId) throw new ApiError(StatusCodes.FORBIDDEN, 'Doctor must be assigned to a hospital to access files')
  return hospitalId
}

const ensureSameHospital = async (
  currentDoctor: { profile_id?: unknown },
  patient: { hospital_id?: unknown },
  targetDoctor?: { profile_id?: unknown }
) => {
  const currentHospitalId = await getDoctorHospitalId(currentDoctor)
  const patientHospitalId = patient.hospital_id ? String(patient.hospital_id) : undefined
  const targetHospitalId = targetDoctor ? await getDoctorHospitalId(targetDoctor) : undefined

  if (!currentHospitalId || !patientHospitalId) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Doctor and patient must both be assigned to a hospital')
  }
  if (currentHospitalId !== patientHospitalId) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Cross-tenant patient access is not allowed')
  }
  if (targetDoctor && !targetHospitalId) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'All doctors must be assigned to a hospital before reassignment')
  }
  if (targetHospitalId && targetHospitalId !== patientHospitalId) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Cross-tenant doctor reassignment is not allowed')
  }
  if (currentHospitalId && targetHospitalId && currentHospitalId !== targetHospitalId) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Cross-tenant doctor reassignment is not allowed')
  }
  return currentHospitalId
}

const doctorOwnedPatientFilter = (
  patientProfileId: unknown,
  doctor: { _id: unknown; profile_id?: unknown },
  hospitalId?: unknown,
) => {
  const resolvedHospitalId = getObjectIdString(hospitalId)
  return {
    _id: getObjectIdString(patientProfileId) ?? String(patientProfileId),
    assigned_doctor_id: { $in: getDoctorOwnershipIds(doctor) },
    account_status: 'Active' as const,
    ...(resolvedHospitalId ? { hospital_id: resolvedHospitalId } : {}),
  }
}

const throwOwnershipChanged = (): never => {
  throw new ApiError(StatusCodes.CONFLICT, 'Patient assignment changed while the request was being processed')
}

const ensureReassignmentHospitalAccess = async (
  currentDoctor: { profile_id?: unknown },
  patient: { hospital_id?: unknown },
  targetDoctor: { profile_id?: unknown }
) => {
  const [currentHospitalId, targetHospitalId] = await Promise.all([
    getDoctorHospitalId(currentDoctor),
    getDoctorHospitalId(targetDoctor),
  ])
  const patientHospitalId = patient.hospital_id ? String(patient.hospital_id) : undefined

  if (!currentHospitalId || !patientHospitalId || !targetHospitalId) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'All doctors and the patient must be assigned to a hospital before reassignment')
  }
  if (currentHospitalId !== patientHospitalId || targetHospitalId !== patientHospitalId) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Cross-tenant doctor reassignment is not allowed')
  }
}

const getDoctorUserOrThrow = async (
  userId: string,
  authUser?: AuthUserSnapshot | null,
): Promise<Pick<AuthUserSnapshot, '_id' | 'user_type' | 'profile_id' | 'is_active' | 'hospital_id'>> => {
  // Prefer the authenticated lean snapshot when it is the same principal.
  // is_active is authenticate-time; intentional for request-scoped reuse.
  if (
    authUser &&
    String(authUser._id) === String(userId) &&
    authUser.user_type === UserType.DOCTOR
  ) {
    if (authUser.is_active === false) {
      throw new ApiError(StatusCodes.FORBIDDEN, 'Account is inactive. Please contact support.')
    }
    return authUser
  }
  const doctor = await User.findById(userId).select('_id user_type profile_id is_active')
  if (!doctor || doctor.user_type !== UserType.DOCTOR) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Doctor not found')
  }
  return {
    _id: doctor._id,
    user_type: String(doctor.user_type),
    profile_id: doctor.profile_id,
    is_active: Boolean(doctor.is_active),
  }
}

async function createPatientProfileAndUser(
  createProfile: (session?: mongoose.ClientSession) => Promise<any>,
  createUser: (profileId: mongoose.Types.ObjectId, session?: mongoose.ClientSession) => Promise<any>,
) {
  const session = await mongoose.startSession()
  let profile: any
  let user: any
  try {
    await session.withTransaction(async () => {
      profile = await createProfile(session)
      user = await createUser(profile._id, session)
    })
    return { profile, user }
  } catch (error: any) {
    if (!/Transaction numbers are only allowed|replica set member|Transaction support/i.test(String(error?.message))) {
      throw error
    }
    profile = undefined
    try {
      profile = await createProfile()
      user = await createUser(profile._id)
      return { profile, user }
    } catch (fallbackError) {
      if (profile?._id) {
        try {
          await profile.deleteOne()
        } catch (cleanupError) {
          logger.error('patient_creation.standalone_profile_cleanup_failed', {
            profile_id: String(profile._id),
            error: sanitizeLogText(cleanupError),
          })
        }
      }
      throw fallbackError
    }
  } finally {
    await session.endSession()
  }
}

const loadPatientWithProfile = async <T = any>(
  op_num: string,
  profileProjection?: Record<string, 0 | 1>,
): Promise<{ patientUser: { _id: mongoose.Types.ObjectId; profile_id: mongoose.Types.ObjectId; login_id: string }; patient: T }> => {
  const normalizedOpNum = normalizeLoginId(op_num)
  const profilePipeline: mongoose.PipelineStage.FacetPipelineStage[] = profileProjection
    ? [{ $project: profileProjection }]
    : []
  const rows = await User.aggregate([
    { $match: { login_id: normalizedOpNum, user_type: UserType.PATIENT } },
    { $limit: 2 },
    { $project: { _id: 1, profile_id: 1, login_id: 1 } },
    {
      $lookup: {
        from: PatientProfile.collection.name,
        localField: 'profile_id',
        foreignField: '_id',
        pipeline: profilePipeline,
        as: '_profile',
      },
    },
  ])
  if (rows.length === 0) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Patient not found')
  }
  if (rows.length > 1) {
    throw new ApiError(StatusCodes.CONFLICT, 'Multiple patient accounts found for this OP number. Please contact support.')
  }
  const { _profile, ...patientUser } = rows[0]
  const rawProfile = _profile?.[0]
  if (!rawProfile) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Patient not found')
  }
  const patient = profileProjection
    ? PatientProfile.hydrate(rawProfile, profileProjection).toObject()
    : PatientProfile.hydrate(rawProfile).toObject()
  return { patientUser, patient: patient as T }
}

const getPatientUserOrThrow = async (op_num: string) => {
  const normalizedOpNum = normalizeLoginId(op_num)
  const patientUsers = await User.find({ login_id: normalizedOpNum, user_type: UserType.PATIENT }).limit(2)
  if (patientUsers.length === 0) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Patient not found')
  }
  if (patientUsers.length > 1) {
    throw new ApiError(StatusCodes.CONFLICT, 'Multiple patient accounts found for this OP number. Please contact support.')
  }
  return patientUsers[0]
}

const getPatientProfileOrThrow = async (profileId: unknown, notFoundMessage = 'Patient not found') => {
  const patient = await PatientProfile.findById(profileId)
  if (!patient) {
    throw new ApiError(StatusCodes.NOT_FOUND, notFoundMessage)
  }
  return patient
}


const notifyPatientDoctorUpdate = async (
  patientUserId: unknown,
  doctorId: unknown,
  changeType: DoctorChangeType,
  title: string,
  message: string,
  changedFields: string[] = [],
  options: {
    session?: mongoose.ClientSession
    idempotencyKey?: string
    templateKeyOverride?: string
    templateParams?: Record<string, string>
    extraData?: Record<string, string>
  } = {},
) => {
  // Persists both the in-app notification and durable push outbox before the
  // request completes; queue publication itself remains best-effort.
  await createDoctorUpdateNotification({
    patientUserId,
    changedByDoctorId: doctorId,
    changeType,
    title,
    message,
    changedFields,
    templateKeyOverride: options.templateKeyOverride,
    templateParams: options.templateParams,
    extraData: options.extraData,
    session: options.session,
    idempotencyKey: options.idempotencyKey,
  })

}

const mapNotificationToAppNotificationItem = (notification: any) => ({
  _id: String(notification?._id ?? ''),
  title: notification?.title ?? 'Notification',
  message: notification?.message ?? '',
  type: String(notification?.type ?? 'GENERAL'),
  priority: String(notification?.priority ?? 'MEDIUM'),
  is_read: notification?.is_read === true,
  created_at: notification?.createdAt ? new Date(notification.createdAt) : new Date(0),
  read_at: notification?.read_at ? new Date(notification.read_at) : undefined,
  data: notification?.data,
})

const resolveDoctorStreamUserOrThrow = (req: Request) =>
  resolveStreamUserOrThrow(req, UserType.DOCTOR, hasActiveClinicalHospitalAccess)

export const createDoctorNotificationStreamTicket = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user?.session_id || !req.user?.token_id) {
    throw new ApiError(StatusCodes.UNAUTHORIZED, 'Missing authentication token')
  }
  const securityVersion = Number(req.authUser?.security_version || 0)
  const ticket = await createNotificationStreamTicket({
    userId: String(req.user.user_id),
    userType: UserType.DOCTOR,
    sessionId: req.user.session_id,
    tokenId: req.user.token_id,
    securityVersion,
  })
  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Notification stream ticket created', { ticket }))
})

export const getPatients = asyncHandler(async (req: Request, res: Response) => {
  const { user_id } = req.user
  const doctor = await getDoctorUserOrThrow(user_id, req.authUser)
  const doctorOwnershipIds = getDoctorOwnershipIds(doctor)
  const hospitalId = doctor.hospital_id ?? await getRequiredDoctorHospitalId(doctor)
  const patientQuery = {
    assigned_doctor_id: { $in: doctorOwnershipIds.map(id => new mongoose.Types.ObjectId(id)) },
    account_status: 'Active',
    hospital_id: new mongoose.Types.ObjectId(hospitalId),
  }
  // Keep active membership, account filtering and the login ID join in MongoDB.
  const now = new Date()
  const window = attentionWindow(now)
  const patientProfiles = await PatientProfile.aggregate([
    { $match: patientQuery },
    { $project: {
      demographics: 1, weekly_dosage: 1, hospital_id: 1, assigned_doctor_id: 1, createdAt: 1,
      'inr_history.test_date': 1, 'inr_history.inr_value': 1,
      'inr_history.uploaded_at': 1, 'inr_history.review_status': 1,
      'medical_config.target_inr': 1, 'medical_config.next_review_date': 1,
      'medical_config.therapy_start_date': 1,
      'medical_config.taken_doses': {
        $filter: {
          input: { $ifNull: ['$medical_config.taken_doses', []] },
          as: 'dose',
          cond: { $and: [{ $gte: ['$$dose', window.start] }, { $lt: ['$$dose', window.end] }] },
        },
      },
    } },
    { $lookup: {
      from: User.collection.name,
      localField: '_id',
      foreignField: 'profile_id',
      pipeline: [
        { $match: { is_active: true, user_type: UserType.PATIENT } },
        { $project: { _id: 0, login_id: 1 } },
      ],
      as: 'account',
    } },
    { $unwind: '$account' },
  ])

  const rawSearch = typeof req.query.search === 'string' ? req.query.search.trim().toLowerCase() : ''
  const patients = patientProfiles.filter(p =>
    !rawSearch ||
    String(p.demographics?.name ?? '').toLowerCase().includes(rawSearch) ||
    String(p.account.login_id ?? '').toLowerCase().includes(rawSearch)
  ).map((p) => {
    const { medical_config, weekly_dosage, inr_history, account, ...identity } = p
    return {
      ...identity,
      attention: buildDoctorAttention(p, now, window),
      profile_picture_url: null,
      login_id: account.login_id ?? null,
    }
  }).sort((a, b) => a.attention.priority - b.attention.priority ||
    +new Date(a.attention.waiting_since ?? a.createdAt) - +new Date(b.attention.waiting_since ?? b.createdAt) ||
    String(a._id).localeCompare(String(b._id)))

  const hasPagination = req.query.page !== undefined || req.query.limit !== undefined
  setNoStore(res)
  if (hasPagination) {
    const parsedPage = typeof req.query.page === 'string' ? parseInt(req.query.page, 10) : 1
    const parsedLimit = typeof req.query.limit === 'string' ? parseInt(req.query.limit, 10) : 20
    const page = Number.isFinite(parsedPage) ? Math.max(parsedPage, 1) : 1
    const limit = Number.isFinite(parsedLimit) ? Math.min(Math.max(parsedLimit, 1), 100) : 20
    const total = patients.length
    const paginatedPatients = patients.slice((page - 1) * limit, page * limit)
    res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, "Patients fetched successfully", {
      patients: paginatedPatients,
      pagination: {
        total,
        page,
        limit,
        pages: Math.ceil(total / limit),
        hasNext: page * limit < total,
        hasPrev: page > 1,
      },
    }))
    return
  }

  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, "Patients fetched successfully", { patients }))
})

export const viewPatient = asyncHandler(async (req: Request, res: Response) => {
  const { op_num } = req.params
  const { user_id } = req.user
  const doctor = await getDoctorUserOrThrow(user_id, req.authUser)
  const { patientUser, patient } = await loadPatientWithProfile(op_num)
  if (!isDoctorOwnerOfPatient(patient, doctor)) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Unauthorized Patient Access')
  }
  const requesterHospitalId = await ensureSameHospital(doctor, patient)

  const patientData = stripInternalFields(patient) as any
  patientData.dose_history = buildDoseHistory(patientData)
  if (patientData.profile_picture_url) {
    patientData.profile_picture_url = await resolveAssetDownloadUrlResilient({
      fileAssetId: patientData.profile_picture_file_asset_id,
      legacyObjectKey: patientData.profile_picture_url,
      hospitalId: patient.hospital_id,
      requesterHospitalId,
      ownerUserId: patientUser._id,
      patientProfileId: patient._id,
      purpose: FileAssetPurpose.PATIENT_PROFILE_PICTURE,
      legacyEligible: isLegacyFileReferenceEligible(patientData.createdAt),
    }, { route: 'viewPatient', resourceId: String(patient._id) })
  }

  setNoStore(res)
  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Patient fetched successfully', { patient: patientData }))
})

export const addPatient = asyncHandler(async (req: Request<{}, {}, CreatePatientInput['body']>, res: Response) => {
  if (!req.user) {
    throw new ApiError(StatusCodes.UNAUTHORIZED, 'Unauthorized')
  }

  const doctorUser = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const hospitalId = await getRequiredDoctorHospitalId(doctorUser)

  const { name, op_num, age, gender, contact_no, target_inr_min, target_inr_max, therapy, therapy_start_date,
    prescription, medical_history, kin_name, kin_relation, kin_contact_number } = req.body

  const normalizedOpNum = normalizeLoginId(op_num)

  const existingUser = await User.findOne({ login_id: normalizedOpNum })
  if (existingUser) {
    throw new ApiError(StatusCodes.CONFLICT, 'Patient with this OP number already exists')
  }

  let parsedTherapyStartDate: Date | undefined = undefined;
  if (therapy_start_date) {
    if (therapy_start_date instanceof Date) {
      parsedTherapyStartDate = therapy_start_date;
    } else if (typeof therapy_start_date === 'string') {
      parsedTherapyStartDate = parseStrictDateOnly(therapy_start_date)
    }
  }

  // A phone number is public/predictable patient data and must never be an
  // account password. Issue a strong one-time password and force replacement.
  const tempPassword = generateTemporaryPassword()
  const releaseAssignmentGuard = await acquireDoctorAssignmentGuard(doctorUser._id)
  let patientProfile
  let createdPatientUserId: unknown
  try {
    const guardedDoctorProfile = await DoctorProfile.findById(doctorUser.profile_id).select('hospital_id')
    if (!guardedDoctorProfile?.hospital_id || String(guardedDoctorProfile.hospital_id) !== hospitalId) {
      throw new ApiError(StatusCodes.CONFLICT, 'Doctor hospital changed while the patient was being assigned')
    }
    await stampDoctorProfileFence(doctorUser.profile_id, {
      fenceToken: releaseAssignmentGuard.fenceToken,
      assertOwned: releaseAssignmentGuard.assertOwned,
    })
    await releaseAssignmentGuard.assertOwned()
    const createdPatient = await createPatientProfileAndUser(
      session => PatientProfile.create([{
      assigned_doctor_id: doctorUser._id,
      assigned_doctor_fence: releaseAssignmentGuard.fenceToken,
      hospital_id: hospitalId,
      demographics: {
        name,
        age,
        gender,
        phone: contact_no,
        next_of_kin: { name: kin_name, relation: kin_relation, phone: kin_contact_number },
      },
      medical_config: {
        therapy_drug: therapy,
        therapy_start_date: parsedTherapyStartDate,
        target_inr: {
          min: target_inr_min ?? 2.0,
          max: target_inr_max ?? 3.0,
        },
      },
      medical_history: medical_history ?? undefined,
      weekly_dosage: prescription ?? undefined,
      }], session ? { session } : undefined).then(([profile]) => profile),
      (profileId, session) => User.create([{
      login_id: normalizedOpNum,
      password: tempPassword,
      user_type: UserType.PATIENT,
      profile_id: profileId,
      user_type_model: 'PatientProfile',
      must_change_password: true,
      }], session ? { session } : undefined).then(([user]) => user),
    )
    patientProfile = createdPatient.profile
    createdPatientUserId = createdPatient.user._id
    try {
      await releaseAssignmentGuard.assertOwned()
    } catch (error) {
      const terminal = await terminalizePatientAssignment({
        patientProfileId: createdPatient.profile._id,
        targetDoctorUserId: doctorUser._id,
        targetFence: releaseAssignmentGuard.fenceToken,
        patientHospitalId: hospitalId,
        reason: 'Doctor lifecycle changed after patient creation committed',
        targetGuard: releaseAssignmentGuard,
      })
      patientProfile = terminal.patient
      if (terminal.state === 'QUARANTINED') {
        await User.updateOne(
          { _id: createdPatient.user._id, profile_id: createdPatient.profile._id },
          { $set: { is_active: false } },
        )
        throw error
      }
    }
  } finally {
    await releaseAssignmentGuard()
  }

  await recordDoctorAudit({
    req,
    actor: doctorUser,
    action: AuditAction.USER_CREATE,
    description: 'Doctor onboarded a new patient',
    resourceType: 'Patient',
    resourceId: String(patientProfile._id),
    resourceHospitalId: hospitalId,
    metadata: {
      op_num: normalizedOpNum,
      patient_user_id: String(createdPatientUserId),
    },
  })

  setNoStore(res)
  res.status(StatusCodes.CREATED).json(new ApiResponse(StatusCodes.CREATED, 'Patient created successfully', {
    patient: stripInternalFields(patientProfile),
    temporary_password: tempPassword,
    must_change_password: true,
  }))
})

export const reassignPatient = asyncHandler(async (
  req: Request<ReassignPatientInput['params'], {}, ReassignPatientInput['body']>,
  res: Response
) => {
  const { op_num } = req.params
  const { new_doctor_id } = req.body

  const currentDoctorUser = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const patientUser = await getPatientUserOrThrow(op_num)
  const existingPatientProfile = await getPatientProfileOrThrow(patientUser.profile_id)
  if (!isDoctorOwnerOfPatient(existingPatientProfile, currentDoctorUser)) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Unauthorized Patient Access')
  }

  const doctorUser = await User.findOne({ login_id: normalizeLoginId(new_doctor_id), user_type: UserType.DOCTOR })
  if (!doctorUser) {
    throw new ApiError(StatusCodes.BAD_REQUEST, 'Target doctor not found')
  }
  if (!doctorUser.is_active) {
    throw new ApiError(StatusCodes.BAD_REQUEST, 'Target doctor is inactive')
  }
  if (String(currentDoctorUser._id) === String(doctorUser._id)) {
    throw new ApiError(StatusCodes.BAD_REQUEST, 'Patient is already assigned to this doctor')
  }
  await ensureReassignmentHospitalAccess(currentDoctorUser, existingPatientProfile, doctorUser)
  ensurePatientActive(existingPatientProfile)

  // Pre-fetch copy template and target doctor display name before entering the transaction.
  const [copy, targetDoctorProfilePre] = await Promise.all([
    getServerCopy(patientUser.preferred_locale),
    DoctorProfile.findById(doctorUser.profile_id).select('name').lean(),
  ])
  const targetDoctorDisplayName = targetDoctorProfilePre?.name?.trim() || doctorUser.login_id || normalizeLoginId(new_doctor_id)

  const doctorGuards = await acquireDoctorAssignmentGuards([currentDoctorUser._id, doctorUser._id])
  const releaseCurrentDoctorGuard = doctorGuards.byId.get(String(currentDoctorUser._id))!
  const releaseAssignmentGuard = doctorGuards.byId.get(String(doctorUser._id))!
  let patient
  try {
    const guardedTargetProfile = await DoctorProfile.findById(doctorUser.profile_id).select('hospital_id')
    if (
      !guardedTargetProfile?.hospital_id ||
      String(guardedTargetProfile.hospital_id) !== String(existingPatientProfile.hospital_id)
    ) {
      throw new ApiError(StatusCodes.CONFLICT, 'Target doctor hospital changed while reassignment was being applied')
    }
    await stampDoctorProfileFence(doctorUser.profile_id, {
      fenceToken: releaseAssignmentGuard.fenceToken,
      assertOwned: releaseAssignmentGuard.assertOwned,
    })
    await stampDoctorProfileFence(currentDoctorUser.profile_id, {
      fenceToken: releaseCurrentDoctorGuard.fenceToken,
      assertOwned: releaseCurrentDoctorGuard.assertOwned,
    })
    await releaseAssignmentGuard.assertOwned()
    await releaseCurrentDoctorGuard.assertOwned()
    const reassignmentSession = await mongoose.startSession()
    try {
      await reassignmentSession.withTransaction(async () => {
        patient = await PatientProfile.findOneAndUpdate(
          doctorOwnedPatientFilter(patientUser.profile_id, currentDoctorUser, existingPatientProfile.hospital_id),
          {
            $set: {
              assigned_doctor_id: doctorUser._id,
              assigned_doctor_fence: releaseAssignmentGuard.fenceToken,
            },
          },
          { new: true, runValidators: true, session: reassignmentSession }
        )
        if (!patient) throwOwnershipChanged()
        await releaseAssignmentGuard.assertOwned()
        await releaseCurrentDoctorGuard.assertOwned()
        await notifyPatientDoctorUpdate(
          patientUser._id,
          currentDoctorUser._id,
          'DOCTOR_REASSIGNED',
          copy('notification.reassigned.title'),
          copy('notification.reassigned.message', { doctor: targetDoctorDisplayName }),
          ['assigned_doctor_id'],
          {
            session: reassignmentSession,
            templateParams: { doctor: targetDoctorDisplayName },
            idempotencyKey: `doctor-reassignment:${patient._id}:${currentDoctorUser._id}:${doctorUser._id}:${releaseAssignmentGuard.fenceToken}`,
          },
        )
      })
    } finally {
      await reassignmentSession.endSession()
    }
    if (patient) {
      try {
        await releaseAssignmentGuard.assertOwned()
        await releaseCurrentDoctorGuard.assertOwned()
      } catch (error) {
        const terminal = await terminalizePatientAssignment({
          patientProfileId: patient._id,
          targetDoctorUserId: doctorUser._id,
          targetFence: releaseAssignmentGuard.fenceToken,
          patientHospitalId: existingPatientProfile.hospital_id,
          previousDoctorId: currentDoctorUser._id,
          reason: 'Target doctor lifecycle changed after reassignment commit',
          targetGuard: releaseAssignmentGuard,
        })
        if (terminal.state === 'COMMITTED') {
          patient = terminal.patient
          // The clinical write is already valid and committed. A superseded
          // cleanup lease must not turn that success into a retryable failure.
          logger.warn('patient_reassignment.committed_after_lease_superseded', {
            patient_id: String(patient._id),
            target_doctor_id: String(doctorUser._id),
          })
        } else if (terminal.state === 'QUARANTINED') {
          const quarantined = terminal.patient
          logger.error('patient_reassignment.assignment_conflict', {
            patient_id: String(patient._id),
            attempted_doctor_id: String(doctorUser._id),
            quarantine_persisted: Boolean(quarantined),
            error: sanitizeLogText(error),
          })
          await recordDoctorAudit({
            req,
            actor: currentDoctorUser,
            action: AuditAction.PATIENT_REASSIGN,
            description: 'Doctor reassignment entered assignment-conflict review',
            resourceType: 'Patient',
            resourceId: String(patient._id),
            resourceHospitalId: patient.hospital_id,
            success: false,
            errorMessage: 'assignment_conflict',
            metadata: {
              patient_user_id: String(patientUser._id),
              previous_doctor_id: String(currentDoctorUser._id),
              attempted_doctor_id: String(doctorUser._id),
              quarantine_persisted: Boolean(quarantined),
            },
          })
          throw new ApiError(StatusCodes.CONFLICT,
            'Patient assignment entered conflict review; no clinical discharge was recorded')
        } else {
          throw new ApiError(StatusCodes.CONFLICT, 'Patient assignment was superseded by another request')
        }
      }
    }
  } finally {
    await doctorGuards.releaseAll()
  }
  if (!patient) throwOwnershipChanged()

  // Notify receiving doctor (best-effort; never fail a committed clinical transfer).
  try {
    if (await isFeatureEnabled('notifications_enabled')) {
      const doctorNotification = await Notification.create({
        user_id: doctorUser._id,
        type: NotificationType.PATIENT_REASSIGNED,
        priority: NotificationPriority.HIGH,
        title: formatLocalizedTemplate(doctorUser.preferred_locale, 'Patient assigned to your roster'),
        message: formatLocalizedTemplate(doctorUser.preferred_locale, 'A patient case has been reassigned to your roster.'),
        data: {
          template_key: 'assignment',
          patient_id: String(patient._id),
          patient_op: String(patientUser.login_id ?? ''),
          previous_doctor_id: String(currentDoctorUser._id),
        },
        push_delivery_required: true,
        expires_at: new Date(Date.now() + 90 * 24 * 60 * 60 * 1000),
      })
      await Promise.allSettled([
        publishClinicalNotificationToUser(String(doctorUser._id), 'notification', {
          id: String(doctorNotification._id),
          title: doctorNotification.title,
          message: doctorNotification.message,
          type: doctorNotification.type,
          priority: doctorNotification.priority,
          is_read: doctorNotification.is_read,
          created_at: doctorNotification.createdAt,
          data: doctorNotification.data,
        }),
        enqueueNotificationPush({
          notificationId: String(doctorNotification._id),
          userId: String(doctorUser._id),
          title: doctorNotification.title,
          body: doctorNotification.message,
          data: {
            notification_type: NotificationType.PATIENT_REASSIGNED,
            patient_id: String(patient._id),
          },
        }),
      ])
    }
  } catch (notifyError) {
    logger.error('patient_reassignment.receiving_doctor_notify_failed', {
      patient_id: String(patient._id),
      target_doctor_id: String(doctorUser._id),
      error: sanitizeLogText(notifyError),
    })
  }

  await recordDoctorAudit({
    req,
    actor: currentDoctorUser,
    action: AuditAction.PATIENT_REASSIGN,
    description: 'Doctor reassigned patient successfully',
    resourceType: 'Patient',
    resourceId: String(patient._id),
    resourceHospitalId: patient.hospital_id,
    success: true,
    metadata: {
      patient_user_id: String(patientUser._id),
      previous_doctor_id: String(currentDoctorUser._id),
      assigned_doctor_id: String(doctorUser._id),
    },
  })

  setNoStore(res)
  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Patient reassigned successfully', { patient: stripInternalFields(patient) }))
})

export const editPatientDosage = asyncHandler(async (
  req: Request<EditPatientDosageInput['params'], {}, EditPatientDosageInput['body']>,
  res: Response
) => {
  const { op_num } = req.params
  const { prescription } = req.body

  const doctor = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const patientUser = await getPatientUserOrThrow(op_num)
  const patientProfile = await getPatientProfileOrThrow(patientUser.profile_id)
  if (!isDoctorOwnerOfPatient(patientProfile, doctor)) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Unauthorized Patient Access')
  }
  await ensureSameHospital(doctor, patientProfile)
  ensurePatientActive(patientProfile)

  const patient = await PatientProfile.findOneAndUpdate(
    doctorOwnedPatientFilter(patientUser.profile_id, doctor, patientProfile.hospital_id),
    {
      $set: { weekly_dosage: prescription },
    },
    { new: true, runValidators: true }
  )
  if (!patient) throwOwnershipChanged()

  const copy = await getServerCopy(patientUser.preferred_locale)
  await notifyPatientDoctorUpdate(
    patientUser._id,
    doctor._id,
    'DOSAGE_UPDATED',
    copy('notification.dosageUpdated.title'),
    copy('notification.dosageUpdated.message'),
    ['weekly_dosage']
  )

  await recordDoctorAudit({
    req,
    actor: doctor,
    action: AuditAction.DOSAGE_UPDATE,
    description: 'Doctor updated patient weekly dosage schedule',
    resourceType: 'Patient',
    resourceId: String(patient._id),
    resourceHospitalId: patient.hospital_id,
    metadata: {
      op_num: normalizeLoginId(op_num),
      patient_user_id: String(patientUser._id),
    },
  })

  setNoStore(res)
  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Dosage updated successfully', { patient: stripInternalFields(patient) }))
})

export const getReports = asyncHandler(async (
  req: Request<PatientReportsQueryInput['params'], {}, {}, PatientReportsQueryInput['query']>,
  res: Response
) => {
  const { op_num } = req.params

  const doctor = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const { patientUser, patient } = await loadPatientWithProfile(op_num, {
    _id: 1,
    assigned_doctor_id: 1,
    hospital_id: 1,
    inr_history: 1,
    'medical_config.target_inr': 1,
  })
  if (!isDoctorOwnerOfPatient(patient, doctor)) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Unauthorized Doctor to View The Patient')
  }
  const requesterHospitalId = await ensureSameHospital(doctor, patient)

  const { targetInrMin, targetInrMax } = getSafeInrTargetRange(patient.medical_config?.target_inr)
  const query = (req.validatedQuery ?? req.query) as PatientReportsQueryInput['query']
  const includeUrls = String(query.include_urls ?? '').toLowerCase() === 'true'
  const history = (patient?.inr_history || []).map((report) => {
    const reportObj = typeof (report as any).toObject === 'function'
      ? (report as any).toObject()
      : { ...(report as any) }
    return {
      ...reportObj,
      target_inr_min: targetInrMin,
      target_inr_max: targetInrMax,
    }
  })

  let inrHistory = history
  if (includeUrls) {
    // Only resolve rows with a file reference so dangling asset ids cannot 404 the list.
    const resolveIndexes: number[] = []
    const resolveInputs = history.flatMap((reportObj: any, index: number) => {
      if (!reportObj.file_url) return []
      resolveIndexes.push(index)
      return [{
        fileAssetId: reportObj.file_asset_id,
        legacyObjectKey: reportObj.file_url,
        hospitalId: patient.hospital_id,
        requesterHospitalId,
        ownerUserId: patientUser._id,
        patientProfileId: patient._id,
        purpose: FileAssetPurpose.INR_REPORT,
        legacyEligible: isLegacyFileReferenceEligible(reportObj.uploaded_at),
      }]
    })
    let urls: Array<string | null>
    try {
      urls = await resolveAssetDownloadUrls(resolveInputs)
    } catch (error) {
      if (error instanceof ApiError && error.statusCode === StatusCodes.NOT_FOUND) {
        urls = await Promise.all(
          resolveInputs.map((input, idx) =>
            resolveAssetDownloadUrlResilient(input, {
              route: 'getReports',
              resourceId: String(history[resolveIndexes[idx]]?._id ?? ''),
            }),
          ),
        )
      } else {
        throw error
      }
    }
    const urlByHistoryIndex = new Map<number, string | null>()
    resolveIndexes.forEach((historyIndex, i) => {
      urlByHistoryIndex.set(historyIndex, urls[i] ?? null)
    })
    inrHistory = history.map((reportObj: any, index: number) => ({
      ...reportObj,
      file_url: urlByHistoryIndex.has(index) ? urlByHistoryIndex.get(index) : reportObj.file_url,
    }))
  }

  setNoStore(res)
  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'INR reports fetched successfully', { inr_history: inrHistory }))
})

export const updateReport = asyncHandler(async (req: Request<UpdateReportInput['params'], {}, UpdateReportInput['body']>, res: Response) => {
  const { op_num, report_id } = req.params
  const { notes, is_critical, mark_reviewed } = req.body

  const doctor = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const patientUser = await getPatientUserOrThrow(op_num)
  const patientProfile = await getPatientProfileOrThrow(patientUser.profile_id)
  if (!isDoctorOwnerOfPatient(patientProfile, doctor)) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Unauthorized Patient Access')
  }
  await ensureSameHospital(doctor, patientProfile)
  ensurePatientActive(patientProfile)

  const existingReport = patientProfile.inr_history.id(report_id)
  if (!existingReport) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Report not found')
  }

  const existingNotes = (existingReport.notes ?? '').trim()
  const notesChanged = notes !== undefined && notes !== existingNotes
  const criticalChanged = is_critical !== undefined && is_critical !== Boolean(existingReport.is_critical)
  const reviewedNow = Boolean(mark_reviewed && existingReport.review_status !== 'reviewed')

  const changedFields: string[] = []
  const reportSet: Record<string, unknown> = {}
  if (notesChanged) {
    changedFields.push('inr_history.notes')
    reportSet['inr_history.$.notes'] = notes
  }
  if (criticalChanged) {
    changedFields.push('inr_history.is_critical')
    reportSet['inr_history.$.is_critical'] = is_critical
  }
  if (reviewedNow) {
    changedFields.push('inr_history.review_status')
    reportSet['inr_history.$.review_status'] = 'reviewed'
    reportSet['inr_history.$.reviewed_at'] = new Date()
    reportSet['inr_history.$.reviewed_by'] = doctor._id
  }
  let report = existingReport
  if (changedFields.length > 0) {
    const updatedPatient = await PatientProfile.findOneAndUpdate(
      {
        ...doctorOwnedPatientFilter(patientUser.profile_id, doctor, patientProfile.hospital_id),
        'inr_history._id': report_id,
      },
      { $set: reportSet },
      { new: true, runValidators: true },
    )
    if (!updatedPatient) throwOwnershipChanged()
    report = updatedPatient.inr_history.id(report_id)!
  }

  if (changedFields.length > 0) {
    const copy = await getServerCopy(patientUser.preferred_locale)
    const notificationTitle = reviewedNow
      ? copy('notification.reportReviewed.title')
      : copy('notification.reportUpdated.title')
    const notificationMessage = reviewedNow
      ? copy('notification.reportReviewed.message')
      : copy('notification.reportUpdated.message')
    await notifyPatientDoctorUpdate(
      patientUser._id,
      doctor._id,
      'REPORT_UPDATED',
      notificationTitle,
      notificationMessage,
      changedFields,
      {
        templateKeyOverride: reviewedNow ? 'reportReviewed' : 'reportUpdated',
        extraData: {
          report_id: String(report_id),
          review_outcome: reviewedNow ? 'reviewed' : 'notes_updated',
        },
      },
    )
    await recordDoctorAudit({
      req,
      actor: doctor,
      action: AuditAction.REPORT_UPDATE,
      description: reviewedNow
        ? 'Doctor reviewed patient INR report'
        : 'Doctor updated patient INR report notes',
      resourceType: 'Report',
      resourceId: String(report_id),
      resourceHospitalId: patientProfile.hospital_id,
      metadata: {
        op_num: normalizeLoginId(op_num),
        patient_id: String(patientProfile._id),
        changed_fields: changedFields,
      },
    })
  }

  setNoStore(res)
  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Report updated successfully', { report }))
})

export const updateNextReview = asyncHandler(async (
  req: Request<UpdateNextReviewInput['params'], {}, UpdateNextReviewInput['body']>,
  res: Response
) => {
  const { date } = req.body
  const { op_num } = req.params
  const parsedDate = typeof date === 'string' ? parseStrictDateOnly(date) : undefined
  if (!parsedDate) throw new ApiError(StatusCodes.BAD_REQUEST, 'Date must be a valid calendar date in DD-MM-YYYY format')

  const doctor = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const patientUser = await getPatientUserOrThrow(op_num)
  const patientProfile = await getPatientProfileOrThrow(patientUser.profile_id)
  if (!isDoctorOwnerOfPatient(patientProfile, doctor)) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Unauthorized Patient Access')
  }
  await ensureSameHospital(doctor, patientProfile)
  ensurePatientActive(patientProfile)

  const therapyStart = patientProfile.medical_config?.therapy_start_date
  if (therapyStart && parsedDate.getTime() < new Date(therapyStart).getTime()) {
    throw new ApiError(StatusCodes.BAD_REQUEST, 'Next review date cannot be before therapy started')
  }

  const reviewFilter: any = doctorOwnedPatientFilter(patientUser.profile_id, doctor, patientProfile.hospital_id)
  reviewFilter.$and = [{
    $or: [
      { 'medical_config.therapy_start_date': { $exists: false } },
      { 'medical_config.therapy_start_date': null },
      { 'medical_config.therapy_start_date': { $lte: parsedDate } },
    ],
  }]
  const patient = await PatientProfile.findOneAndUpdate(
    reviewFilter,
    {
      $set: { 'medical_config.next_review_date': parsedDate },
    },
    { new: true, runValidators: true }
  )
  if (!patient) {
    const stillOwned = await PatientProfile.exists(
      doctorOwnedPatientFilter(patientUser.profile_id, doctor, patientProfile.hospital_id),
    )
    if (stillOwned) throw new ApiError(StatusCodes.CONFLICT, 'Therapy start changed while the review date was being applied')
    throwOwnershipChanged()
  }

  const copy = await getServerCopy(patientUser.preferred_locale)
  await notifyPatientDoctorUpdate(
    patientUser._id,
    doctor._id,
    'NEXT_REVIEW_UPDATED',
    copy('notification.reviewUpdated.title'),
    copy('notification.reviewUpdated.message', { date }),
    ['medical_config.next_review_date'], { templateParams: { date: String(date) } }
  )

  await recordDoctorAudit({
    req,
    actor: doctor,
    action: AuditAction.CONFIG_UPDATE,
    description: 'Doctor updated patient next review date',
    resourceType: 'Patient',
    resourceId: String(patient._id),
    resourceHospitalId: patient.hospital_id,
    metadata: {
      op_num: normalizeLoginId(op_num),
      field: 'next_review_date',
    },
  })

  setNoStore(res)
  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Next review date updated successfully', { patient: stripInternalFields(patient) }))
})

export const UpdateInstructions = asyncHandler(async (
  req: Request<UpdateInstructionsInput['params'], {}, UpdateInstructionsInput['body']>,
  res: Response
) => {
  const { instructions } = req.body
  const { op_num } = req.params

  const doctor = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const patientUser = await getPatientUserOrThrow(op_num)
  const patientProfile = await getPatientProfileOrThrow(patientUser.profile_id)
  if (!isDoctorOwnerOfPatient(patientProfile, doctor)) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Unauthorized Patient Access')
  }
  await ensureSameHospital(doctor, patientProfile)
  ensurePatientActive(patientProfile)

  const patient = await PatientProfile.findOneAndUpdate(
    doctorOwnedPatientFilter(patientUser.profile_id, doctor, patientProfile.hospital_id),
    {
      $set: { 'medical_config.instructions': instructions },
    },
    { new: true, runValidators: true }
  )
  if (!patient) throwOwnershipChanged()

  const copy = await getServerCopy(patientUser.preferred_locale)
  await notifyPatientDoctorUpdate(
    patientUser._id,
    doctor._id,
    'INSTRUCTIONS_UPDATED',
    copy('notification.instructionsUpdated.title'),
    copy('notification.instructionsUpdated.message'),
    ['medical_config.instructions']
  )

  await recordDoctorAudit({
    req,
    actor: doctor,
    action: AuditAction.CONFIG_UPDATE,
    description: 'Doctor updated patient care instructions',
    resourceType: 'Patient',
    resourceId: String(patient._id),
    resourceHospitalId: patient.hospital_id,
    metadata: {
      op_num: normalizeLoginId(op_num),
      field: 'instructions',
      count: instructions.length,
    },
  })

  setNoStore(res)
  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Instructions updated successfully', { patient: stripInternalFields(patient) }))
})

export const getProfile = asyncHandler(async (req: Request, res: Response) => {
  const userIdStr = String(req.user.user_id)
  if (!mongoose.Types.ObjectId.isValid(userIdStr)) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Doctor not found')
  }

  const [doctorRow] = await User.aggregate([
    { $match: { _id: new mongoose.Types.ObjectId(userIdStr), user_type: UserType.DOCTOR } },
    {
      $project: {
        password: 0,
        salt: 0,
        password_history: 0,
        admin_mfa: 0,
        failed_login_attempts: 0,
        locked_until: 0,
        last_failed_login_at: 0,
      },
    },
    {
      $lookup: {
        from: DoctorProfile.collection.name,
        localField: 'profile_id',
        foreignField: '_id',
        as: '_doctorProfile',
      },
    },
    {
      $addFields: {
        _profileDoc: { $arrayElemAt: ['$_doctorProfile', 0] },
      },
    },
    {
      $lookup: {
        from: PatientProfile.collection.name,
        let: {
          docUserId: '$_id',
          docProfileId: '$profile_id',
          docHospitalId: '$_profileDoc.hospital_id',
        },
        pipeline: [
          {
            $match: {
              account_status: 'Active',
              $expr: {
                $and: [
                  { $eq: [{ $type: '$$docHospitalId' }, 'objectId'] },
                  { $eq: ['$hospital_id', '$$docHospitalId'] },
                  { $in: ['$assigned_doctor_id', ['$$docUserId', '$$docProfileId']] },
                ],
              },
            },
          },
          { $project: { _id: 1 } },
          {
            $lookup: {
              from: User.collection.name,
              localField: '_id',
              foreignField: 'profile_id',
              pipeline: [
                { $match: { user_type: UserType.PATIENT, is_active: true } },
                { $project: { _id: 1 } },
                { $limit: 1 },
              ],
              as: '_activeAccount',
            },
          },
          { $match: { '_activeAccount.0': { $exists: true } } },
          { $count: 'n' },
        ],
        as: '_patientCount',
      },
    },
    { $project: { _doctorProfile: 0 } },
  ])

  if (!doctorRow) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Doctor not found')
  }

  const { _profileDoc, _patientCount, ...doctorAccount } = doctorRow
  const doctorProfile = _profileDoc ? DoctorProfile.hydrate(_profileDoc).toObject() : null
  const patientsCount = Number(_patientCount?.[0]?.n ?? 0)
  let profilePictureUrl = null

  if (doctorProfile?.profile_picture_url) {
    profilePictureUrl = await resolveAssetDownloadUrlResilient({
      fileAssetId: doctorProfile.profile_picture_file_asset_id,
      legacyObjectKey: doctorProfile.profile_picture_url,
      hospitalId: doctorProfile.hospital_id,
      requesterHospitalId: doctorProfile.hospital_id,
      ownerUserId: doctorAccount._id,
      purpose: FileAssetPurpose.DOCTOR_PROFILE_PICTURE,
      legacyEligible: isLegacyFileReferenceEligible(doctorProfile.createdAt),
    }, { route: 'getProfile', resourceId: String(doctorProfile._id) })
  }

  const doctorData = stripInternalFields(doctorAccount) as any
  const sanitizedProfile = doctorProfile ? stripInternalFields(doctorProfile) : undefined

  const response = {
    doctor: {
      ...doctorData,
      profile_id: {
        ...sanitizedProfile,
        profile_picture_url: profilePictureUrl
      }
    },
    patients_count: patientsCount
  }

  setNoStore(res)
  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Profile fetched successfully', response))
})

export const UpdateProfile = asyncHandler(async (req: Request<{}, {}, UpdateProfileInput["body"]>, res: Response) => {
  const { name, contact_number, department } = req.body
  const { user_id } = req.user
  const doctorUser = await getDoctorUserOrThrow(user_id, req.authUser)
  // Load profile by id (auth snapshot is lean and has no populate()).
  const currentProfile = await DoctorProfile.findById(doctorUser.profile_id)
  if (!currentProfile) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Doctor profile not found')
  }
  const profileUpdate: any = {}
  if (name !== undefined) profileUpdate.name = name
  if (department !== undefined) profileUpdate.department = department
  if (contact_number !== undefined) {
    const clearing = contact_number === null || contact_number === ''
    const existingNormalized = currentProfile.contact_number
      ? normalizeIndianPrimaryPhoneNumber(currentProfile.contact_number)
      : ''
    if (clearing) {
      profileUpdate.contact_number = ''
      if (existingNormalized !== '') {
        profileUpdate.phone_verification = { status: 'PENDING' }
      }
    } else {
      profileUpdate.contact_number = contact_number
      if (contact_number !== existingNormalized) {
        profileUpdate.phone_verification = { status: 'PENDING' }
      }
    }
  }
  const updatedProfile = await DoctorProfile.findByIdAndUpdate(
    currentProfile._id,
    profileUpdate,
    { new: true, runValidators: true }
  )
  if (!updatedProfile) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Doctor profile not found')
  }

  await recordDoctorAudit({
    req,
    actor: doctorUser,
    action: AuditAction.PROFILE_UPDATE,
    description: 'Doctor updated profile details',
    resourceType: 'DoctorProfile',
    resourceId: String(updatedProfile._id),
    resourceHospitalId: updatedProfile.hospital_id,
    metadata: {
      updated_fields: Object.keys(profileUpdate),
    },
  })

  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Profile updated successfully'))
})

export const getDoctors = asyncHandler(async (req: Request, res: Response) => {
  const doctorUser = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const hospitalId = await getDoctorHospitalId(doctorUser)

  // Peer-facing list: explicit allowlist only (exclude lockout/MFA/auth material).
  // Filter by hospital at the profile query so multi-tenant lists do not load
  // every doctor in the deployment into memory.
  let doctors: any[]
  if (hospitalId) {
    const peerProfiles = await DoctorProfile.find({ hospital_id: hospitalId })
      .select('_id name department contact_number hospital_id')
      .lean()
    const profileIds = peerProfiles.map((profile) => profile._id)
    const users = await User.find({
      user_type: UserType.DOCTOR,
      is_active: true,
      profile_id: { $in: profileIds },
    })
      .select('_id login_id user_type user_type_model profile_id is_active createdAt updatedAt')
      .lean()
    const profilesById = new Map(
      peerProfiles.map((profile) => [String(profile._id), { ...profile, profile_picture_url: null }]),
    )
    doctors = users.map((user) => ({
      ...user,
      profile_id: profilesById.get(String(user.profile_id)) ?? user.profile_id,
    }))
  } else {
    // Tenantless doctors only see themselves (legacy migration path).
    const self = await User.findOne({
      _id: doctorUser._id,
      user_type: UserType.DOCTOR,
      is_active: true,
    })
      .populate({
        path: 'profile_id',
        select: '_id name department contact_number hospital_id',
      })
      .select('_id login_id user_type user_type_model profile_id is_active createdAt updatedAt')
      .lean()
    doctors = self
      ? [{
          ...self,
          profile_id: self.profile_id && typeof self.profile_id === 'object'
            ? { ...(self.profile_id as unknown as Record<string, unknown>), profile_picture_url: null }
            : self.profile_id,
        }]
      : []
  }

  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, "Doctors fetched successfully", { doctors }))
})

export const getReport = asyncHandler(async (req: Request, res: Response) => {
  const { report_id, op_num } = req.params

  if (!mongoose.Types.ObjectId.isValid(report_id)) {
    throw new ApiError(StatusCodes.BAD_REQUEST, 'Invalid report_id or op_num')
  }

  const doctor = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const patientUser = await getPatientUserOrThrow(op_num)
  const patientProfile = await getPatientProfileOrThrow(patientUser.profile_id)

  if (!isDoctorOwnerOfPatient(patientProfile, doctor)) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Unauthorized Doctor to View The Patient')
  }
  const requesterHospitalId = await ensureSameHospital(doctor, patientProfile)

  const report = patientProfile.inr_history.id(report_id)
  if (!report) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Report not found')
  }
  const downloadUrl = await resolveAssetDownloadUrl({
    fileAssetId: report.file_asset_id,
    legacyObjectKey: report.file_url,
    hospitalId: patientProfile.hospital_id,
    requesterHospitalId,
    ownerUserId: patientUser._id,
    patientProfileId: patientProfile._id,
    purpose: FileAssetPurpose.INR_REPORT,
    legacyEligible: isLegacyFileReferenceEligible(report.uploaded_at),
  })
  const { targetInrMin, targetInrMax } = getSafeInrTargetRange(
    patientProfile.medical_config?.target_inr,
  )
  const reportResponse = {
    ...report.toObject(),
    file_url: downloadUrl,
    target_inr_min: targetInrMin,
    target_inr_max: targetInrMax,
  }
  setNoStore(res)
  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Report fetched successfully', { report: reportResponse }))
})

export const updateProfilePicture = asyncHandler(async (req: Request, res: Response) => {
  if (!req.file) {
    throw new ApiError(StatusCodes.BAD_REQUEST, "Image is required for setting up profile picture")
  }
  const allowedMimeTypes = ['image/png', 'image/jpeg', 'image/jpg', 'image/webp']
  if (!allowedMimeTypes.includes(req.file.mimetype)) {
    throw new ApiError(StatusCodes.BAD_REQUEST, 'Invalid file type. Only PNG, JPEG, JPG, and WEBP images are allowed')
  }
  const { user_id } = req.user
  const user = await getDoctorUserOrThrow(user_id, req.authUser)
  if (!user.is_active) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Account is inactive')
  }

  let uploadedFile: Awaited<ReturnType<typeof uploadTrackedFile>>['metadata']
  let fileAsset: Awaited<ReturnType<typeof uploadTrackedFile>>['asset']
  const doctorProfile = await DoctorProfile.findById(user.profile_id)
  if (!doctorProfile) throw new ApiError(StatusCodes.NOT_FOUND, 'Doctor profile not found')
  if (!doctorProfile.hospital_id) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Doctor must be assigned to a hospital before uploading files')
  }
  const hospitalId = String(doctorProfile.hospital_id)
  try {
    const trackedUpload = await uploadTrackedFile(`hospitals/${hospitalId}/profiles/${user._id}`, req.file, {
      hospitalId,
      ownerUserId: user._id,
      purpose: FileAssetPurpose.DOCTOR_PROFILE_PICTURE,
      createdBy: user._id,
    })
    uploadedFile = trackedUpload.metadata
    fileAsset = trackedUpload.asset
  } catch (error) {
    logger.error("Error While Uploading profile to object storage", { error: sanitizeLogText(error) })
    if (error instanceof ApiError) throw error
    if (error instanceof FileValidationError) throw new ApiError(StatusCodes.BAD_REQUEST, error.message)
    if (error instanceof MalwareScanError) {
      throw new ApiError(
        error.code === 'INFECTED' ? StatusCodes.UNPROCESSABLE_ENTITY : StatusCodes.SERVICE_UNAVAILABLE,
        error.message,
      )
    }
    throw new ApiError(StatusCodes.BAD_GATEWAY, 'Failed to upload profile picture to storage')
  }

  const previousAssetId = doctorProfile.profile_picture_file_asset_id
  try {
    // Re-check active membership after the upload so a concurrent hospital move
    // or suspension cannot attach a Hospital A asset to a Hospital B profile.
    const stillActive = await User.findById(user._id).select('is_active').lean()
    if (!stillActive?.is_active) {
      throw new ApiError(StatusCodes.FORBIDDEN, 'Account is inactive')
    }
    const referenceFilter = previousAssetId
      ? { profile_picture_file_asset_id: previousAssetId }
      : { $or: [{ profile_picture_file_asset_id: { $exists: false } }, { profile_picture_file_asset_id: null }] }
    const updated = await DoctorProfile.findOneAndUpdate(
      {
        _id: user.profile_id,
        hospital_id: hospitalId,
        ...referenceFilter,
      },
      {
        profile_picture_url: uploadedFile.key,
        profile_picture_file_asset_id: fileAsset._id,
      },
      { new: true },
    )
    if (!updated) {
      throw new ApiError(
        StatusCodes.CONFLICT,
        'Profile picture or hospital membership changed while the upload was being applied',
      )
    }
  } catch (error) {
    // Compensate only when the new asset was not committed to the profile
    // (includes hospital-move races caught by the hospital_id CAS).
    await compensateFileAsset(fileAsset, error)
    throw error
  }

  // Best-effort retirement of the previous asset; failure must not roll back the new profile picture.
  try {
    await retireReplacedFileAsset({
      fileAssetId: previousAssetId,
      hospitalId,
      ownerUserId: user._id,
      purpose: FileAssetPurpose.DOCTOR_PROFILE_PICTURE,
    })
  } catch (error) {
    logger.warn('Failed to retire replaced doctor profile picture asset', {
      error: sanitizeLogText(error),
      previousAssetId: previousAssetId ? String(previousAssetId) : undefined,
    })
  }

  await recordDoctorAudit({
    req,
    actor: user,
    action: AuditAction.PROFILE_UPDATE,
    description: 'Doctor updated profile picture',
    resourceType: 'DoctorProfile',
    resourceId: String(doctorProfile._id),
    resourceHospitalId: hospitalId,
    metadata: {
      field: 'profile_picture',
      file_asset_id: String(fileAsset._id),
    },
  })

  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, "Profile Picture successfully changed"))
})

export const getDoctorNotifications = asyncHandler(async (
  req: Request<{}, {}, {}, NotificationsQueryInput['query']>,
  res: Response
) => {
  const doctorUser = await getDoctorUserOrThrow(req.user.user_id, req.authUser)

  const query = (req.validatedQuery ?? req.query) as NotificationsQueryInput['query']
  const parsedPage = query.page ? parseInt(query.page, 10) : 1
  const parsedLimit = query.limit ? parseInt(query.limit, 10) : 20
  const page = Number.isFinite(parsedPage) ? Math.max(parsedPage, 1) : 1
  const limit = Number.isFinite(parsedLimit) ? Math.min(Math.max(parsedLimit, 1), 100) : 20
  const isReadFilter = query.is_read === undefined ? undefined : query.is_read === 'true'

  const baseFilter: Record<string, unknown> = {
    user_id: doctorUser._id,
    push_delivery_cancelled_at: { $exists: false },
  }
  const listFilter = isReadFilter === undefined ? baseFilter : { ...baseFilter, is_read: isReadFilter }

  const [notifications, total, separateUnreadCount] = await Promise.all([
    Notification.find(listFilter)
      .sort({ createdAt: -1 })
      .skip((page - 1) * limit)
      .limit(limit)
      .lean(),
    Notification.countDocuments(listFilter),
    isReadFilter === false
      ? Promise.resolve<number | null>(null)
      : Notification.countDocuments({ ...baseFilter, is_read: false }),
  ])

  const unreadCount = isReadFilter === false ? total : (separateUnreadCount ?? 0)
  const pagination = {
    total,
    page,
    limit,
    pages: Math.ceil(total / limit),
    hasNext: page * limit < total,
    hasPrev: page > 1,
  }

  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Notifications fetched successfully', {
    notifications: notifications.map(mapNotificationToAppNotificationItem),
    pagination,
    unread_count: unreadCount,
  }))
})

/** Lightweight badge endpoint: count only, no notification list. */
export const getDoctorNotificationsUnreadCount = asyncHandler(async (req: Request, res: Response) => {
  const doctorUser = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const unreadCount = await Notification.countDocuments({
    user_id: doctorUser._id,
    is_read: false,
    push_delivery_cancelled_at: { $exists: false },
  })
  res.status(StatusCodes.OK).json(new ApiResponse(
    StatusCodes.OK,
    'Unread notification count fetched successfully',
    { unread_count: unreadCount },
  ))
})

export const markDoctorNotificationAsRead = asyncHandler(async (
  req: Request<MarkNotificationReadInput['params']>,
  res: Response
) => {
  const doctorUser = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const { notification_id } = req.params

  const notification = await notificationService.markNotificationRead(
    notification_id,
    String(doctorUser._id),
  )
  if (!notification) {
    throw new ApiError(StatusCodes.NOT_FOUND, 'Notification not found')
  }

  res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Notification marked as read'))
})

export const markAllDoctorNotificationsAsRead = asyncHandler(async (
  req: Request,
  res: Response
) => {
  const doctorUser = await getDoctorUserOrThrow(req.user.user_id, req.authUser)
  const markedCount = await notificationService.markAllNotificationsRead(String(doctorUser._id))

  res.status(StatusCodes.OK).json(new ApiResponse(
    StatusCodes.OK,
    'All notifications marked as read',
    { marked_count: markedCount },
  ))
})

export const streamDoctorNotifications = asyncHandler(async (req: Request, res: Response) => {
  const doctorUser = await resolveDoctorStreamUserOrThrow(req)
  req.setTimeout(0)
  res.setTimeout(0)
  const result = registerUserNotificationStream(String(doctorUser._id), res, {
    ip: req.ip || req.socket.remoteAddress || 'unknown',
  })
  if (result.ok === false) {
    throw new ApiError(
      StatusCodes.TOO_MANY_REQUESTS,
      result.reason === 'user_limit'
        ? 'Too many active notification streams for this user'
        : 'Too many active notification streams from this network',
    )
  }
})
