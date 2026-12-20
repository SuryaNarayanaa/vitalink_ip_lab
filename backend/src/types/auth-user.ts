import type { Types } from 'mongoose'

export type PreloadedAdminAccessSnapshot = {
  profile: {
    _id: Types.ObjectId | string
    admin_role?: unknown
    hospital_id?: Types.ObjectId | string | null
  }
  hospital?: {
    _id: Types.ObjectId | string
    code?: unknown
    status?: unknown
  } | null
  policy?: unknown
}

/**
 * Lean user snapshot loaded during authenticate. Controllers can reuse this
 * instead of a second User.findById for the same principal.
 */
export type AuthUserSnapshot = {
  _id: Types.ObjectId | string
  user_type: string
  profile_id?: Types.ObjectId | string
  /** Hospital validated on this request only. Never sourced from the JWT. */
  hospital_id?: string
  /** Live admin profile/hospital/policy loaded on this request only. Never cached. */
  admin_snapshot?: PreloadedAdminAccessSnapshot
  is_active: boolean
  security_version?: number
  must_change_password?: boolean
  password_changed_at?: Date | string | null
  createdAt?: Date | string
  updatedAt?: Date | string
}
