import { Request, Response, NextFunction } from 'express'
import { StatusCodes } from 'http-status-codes'
import mongoose from 'mongoose'
import { verifyToken, extractTokenFromHeader } from '@alias/utils/jwt.utils'
import { UserType } from '@alias/validators'
import { AuthSession, SystemConfig, User } from '@alias/models'
import { touchSessionLastUsedAt } from '@alias/services/auth-session.service'
import {
  buildHospitalAccessLookupStages,
  interpretHospitalAccessLookup,
  type HospitalAccessLookupDoc,
} from '@alias/services/hospital-access.service'
import { ApiError } from '@alias/utils'
import { getPasswordPolicyState } from '@alias/services/password.service'
import type { AuthUserSnapshot, PreloadedAdminAccessSnapshot } from '@alias/types/auth-user'

type VerifiedJwtPayload = NonNullable<ReturnType<typeof verifyToken>>

type AuthLookupRow = {
  _id: mongoose.Types.ObjectId
  is_active: boolean
  user_type: UserType | string
  profile_id?: mongoose.Types.ObjectId
  must_change_password?: boolean
  password_changed_at?: Date | string | null
  createdAt?: Date | string
  updatedAt?: Date | string
  security_version?: number
  session?: Array<{ _id: mongoose.Types.ObjectId }>
  hospitalAccess?: HospitalAccessLookupDoc[]
  systemConfig?: Array<{ feature_flags?: Map<string, boolean> | Record<string, boolean> }>
}

type PreloadedAuthContext = {
  token: string
  payload: VerifiedJwtPayload
  row: AuthLookupRow | undefined
}

const preloadedAuthByRequest = new WeakMap<Request, PreloadedAuthContext>()

async function loadAuthLookupRow(
  payload: VerifiedJwtPayload,
  includeSystemConfig: boolean,
): Promise<AuthLookupRow | undefined> {
  const userObjectId = new mongoose.Types.ObjectId(payload.user_id)
  const now = new Date()
  const hasValidSessionId = Boolean(
    payload.session_id &&
    payload.token_id &&
    mongoose.Types.ObjectId.isValid(payload.session_id),
  )

  // Validate live User, AuthSession, Profile/Hospital (and optionally
  // SystemConfig) in one server-side round trip. Never caches across requests.
  const pipeline: mongoose.PipelineStage[] = [
    { $match: { _id: userObjectId } },
    {
      $project: {
        is_active: 1,
        user_type: 1,
        profile_id: 1,
        must_change_password: 1,
        password_changed_at: 1,
        createdAt: 1,
        updatedAt: 1,
        security_version: 1,
        _safe_profile_id: {
          $cond: [{ $eq: [{ $type: '$profile_id' }, 'objectId'] }, '$profile_id', null],
        },
      },
    },
    ...(hasValidSessionId ? [{
      $lookup: {
        from: AuthSession.collection.name,
        let: { sv: { $ifNull: ['$security_version', 0] } },
        pipeline: [
          {
            $match: {
              _id: new mongoose.Types.ObjectId(payload.session_id),
              access_token_id: payload.token_id,
              user_id: userObjectId,
              user_type: payload.user_type,
              revoked_at: { $exists: false },
              expires_at: { $gt: now },
              $and: [
                {
                  $or: [
                    { access_expires_at: { $gt: now } },
                    { access_expires_at: { $exists: false } },
                  ],
                },
                { $expr: { $eq: [{ $ifNull: ['$security_version', 0] }, '$$sv'] } },
              ],
            },
          },
          { $project: { _id: 1 } },
        ],
        as: 'session',
      },
    }] : []),
    ...buildHospitalAccessLookupStages(payload.user_type),
    ...(includeSystemConfig ? [{
      $lookup: {
        from: SystemConfig.collection.name,
        pipeline: [
          { $match: { is_active: true } },
          { $project: { _id: 0, feature_flags: 1 } },
          { $limit: 1 },
        ],
        as: 'systemConfig',
      },
    }] : []),
    { $project: { _safe_profile_id: 0 } },
  ]

  const [row] = await User.aggregate<AuthLookupRow>(pipeline)
  return row
}

function evaluateAuthLookupRow(
  payload: VerifiedJwtPayload,
  row: AuthLookupRow | undefined,
  options: { allowPasswordChangeRequired?: boolean } = {},
) {
  if (!row || !row.is_active || row.user_type !== payload.user_type) {
    throw new ApiError(
      !row || row.user_type !== payload.user_type ? StatusCodes.UNAUTHORIZED : StatusCodes.FORBIDDEN,
      !row || row.user_type !== payload.user_type
        ? 'Invalid or expired authentication token.'
        : 'Account is inactive. Please contact support.'
    )
  }

  const matchedSession = row.session?.[0]
  if (!matchedSession) {
    throw new ApiError(StatusCodes.UNAUTHORIZED, 'Invalid or expired authentication token.')
  }
  touchSessionLastUsedAt(matchedSession._id)

  const access = interpretHospitalAccessLookup(row.user_type, row.hospitalAccess)
  if (!access.allowed) {
    throw new ApiError(StatusCodes.FORBIDDEN, 'Hospital is suspended or inactive. Please contact support.')
  }

  const passwordState = getPasswordPolicyState(row)
  if (!options.allowPasswordChangeRequired && passwordState.must_change_password) {
    throw new ApiError(
      StatusCodes.FORBIDDEN,
      passwordState.password_expired
        ? 'Password has expired. Change your password before continuing.'
        : 'Password change is required before continuing.',
    )
  }

  const { session: _session, hospitalAccess: _hospitalAccess, systemConfig: _systemConfig, ...user } = row
  return {
    payload,
    user,
    hospitalId: access.hospitalId,
    ...(access.adminSnapshot ? { adminSnapshot: access.adminSnapshot } : {}),
  } as {
    payload: VerifiedJwtPayload
    user: typeof user
    hospitalId: string | undefined
    adminSnapshot?: PreloadedAdminAccessSnapshot
  }
}

/**
 * Request-scoped preloader used by systemConfig middleware so non-control-plane
 * authenticated requests read live SystemConfig and auth state in one DB round
 * trip without caching either across requests.
 */
export async function preloadAuthAndSystemFlags(req: Request): Promise<{
  featureFlags?: Map<string, boolean> | Record<string, boolean>
} | null> {
  const token = extractTokenFromHeader(req.headers.authorization)
  if (!token) return null

  const payload = verifyToken(token)
  if (!payload || !mongoose.Types.ObjectId.isValid(payload.user_id)) return null

  const row = await loadAuthLookupRow(payload, true)
  preloadedAuthByRequest.set(req, { token, payload, row })
  const systemConfig = row?.systemConfig?.[0]
  return systemConfig ? { featureFlags: systemConfig.feature_flags } : null
}

export function clearPreloadedAuth(req: Request): void {
  preloadedAuthByRequest.delete(req)
}

function takePreloadedAuth(req: Request, token: string): PreloadedAuthContext | undefined {
  const entry = preloadedAuthByRequest.get(req)
  if (!entry) return undefined
  preloadedAuthByRequest.delete(req)
  return entry.token === token ? entry : undefined
}

export const validateAuthToken = async (
  token: string,
  expectedUserType?: UserType,
  options: { allowPasswordChangeRequired?: boolean } = {},
) => {
  const payload = verifyToken(token)

  if (
    !payload ||
    !mongoose.Types.ObjectId.isValid(payload.user_id) ||
    (expectedUserType && payload.user_type !== expectedUserType)
  ) {
    throw new ApiError(StatusCodes.UNAUTHORIZED, 'Invalid or expired authentication token.')
  }

  const row = await loadAuthLookupRow(payload, false)
  return evaluateAuthLookupRow(payload, row, options)
}

/**
 * Authenticate middleware - verifies JWT token from Authorization header
 * Attaches user data to req.user if valid
 */
export const authenticate = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
  try {
    const authHeader = req.headers.authorization
    const token = extractTokenFromHeader(authHeader)

    if (!token) {
      res.status(StatusCodes.UNAUTHORIZED).json({
        success: false,
        message: 'Missing authentication token. Please provide Authorization header with Bearer token.',
      })
      return
    }

    const path = req.originalUrl.split('?')[0]
    const allowPasswordChangeRequired = /\/auth\/(?:me|logout|change-password|admin\/mfa\/totp\/(?:setup|status|activate))\/*$/.test(path)
    const preloaded = takePreloadedAuth(req, token)
    const { payload, user, hospitalId, adminSnapshot } = preloaded
      ? evaluateAuthLookupRow(preloaded.payload, preloaded.row, { allowPasswordChangeRequired })
      : await validateAuthToken(token, undefined, { allowPasswordChangeRequired })
    req.user = payload
    // Request-scoped lean snapshot: avoids a second User.findById in controllers.
    // is_active is fixed at authenticate-time (intentional tradeoff). Mid-request
    // deactivation during long handlers is rare; session/JWT still bound the request.
    const authUser: AuthUserSnapshot = {
      _id: user._id as AuthUserSnapshot['_id'],
      user_type: String(user.user_type),
      profile_id: user.profile_id as AuthUserSnapshot['profile_id'],
      is_active: Boolean(user.is_active),
      hospital_id: hospitalId,
      ...(adminSnapshot ? { admin_snapshot: adminSnapshot } : {}),
      security_version: Number(user.security_version || 0),
      must_change_password: Boolean((user as { must_change_password?: boolean }).must_change_password),
      password_changed_at: (user as { password_changed_at?: Date | string | null }).password_changed_at,
      createdAt: (user as { createdAt?: Date | string }).createdAt,
      updatedAt: (user as { updatedAt?: Date | string }).updatedAt,
    }
    req.authUser = authUser
    next()
  } catch (error) {
    if (error instanceof ApiError) {
      res.status(error.statusCode).json({
        success: false,
        message: error.message,
      })
      return
    }

    res.status(StatusCodes.INTERNAL_SERVER_ERROR).json({
      success: false,
      message: 'Error during authentication.',
    })
  }
}

/**
 * Authorization middleware factory - restricts access to specific user roles
 * @param allowedRoles - Array of UserType values that are allowed
 * @returns Middleware function
 */
export const authorize = (allowedRoles: UserType[]) => {
  return (req: Request, res: Response, next: NextFunction): void => {
    // Check if authenticate middleware has been applied
    if (!req.user) {
      res.status(StatusCodes.UNAUTHORIZED).json({
        success: false,
        message: 'Authentication required.',
      })
      return
    }

    // Check if user role is in allowed roles
    if (!allowedRoles.includes(req.user.user_type)) {
      res.status(StatusCodes.FORBIDDEN).json({
        success: false,
        message: 'Insufficient permissions. Your role does not have access to this resource.',
      })
      return
    }

    next()
  }
}
