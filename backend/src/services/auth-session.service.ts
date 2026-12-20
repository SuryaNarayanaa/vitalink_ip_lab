import crypto from 'crypto'
import mongoose from 'mongoose'
import { AuthSession, SystemConfig, User } from '@alias/models'
import { AuthSessionRevocationReason } from '@alias/models/authsession.model'
import { generateToken } from '@alias/utils/jwt.utils'
import { UserType } from '@alias/validators'
import {
  buildHospitalAccessLookupStages,
  hasActiveHospitalAccess,
  interpretHospitalAccessLookup,
  type HospitalAccessLookupDoc,
} from './hospital-access.service'
import { getSessionTimeoutMinutes, MAX_SESSION_TIMEOUT_MINUTES } from './config.service'
import { config } from '@alias/config'
import logger from '@alias/utils/logger'
import { closeUserStreams } from './realtime-notification.service'
import {
  deactivateAllDeviceTokensForUser,
  deactivateAllDeviceTokensForUsers,
  deactivateDeviceTokensForSession,
} from './device-token.service'

const REFRESH_TOKEN_BYTES = 48
export const SESSION_ACCESS_TOKEN_LIFETIME_SECONDS = MAX_SESSION_TIMEOUT_MINUTES * 60

const hashRefreshToken = (refreshToken: string) =>
  crypto.createHash('sha256').update(refreshToken).digest('hex')

const bestEffortCleanupSessionSideEffects = async (userId: string, sessionId?: string) => {
  closeUserStreams(userId, sessionId)
  try {
    if (sessionId) {
      await deactivateDeviceTokensForSession(userId, sessionId)
    } else {
      await deactivateAllDeviceTokensForUser(userId)
    }
  } catch (error) {
    logger.warn('auth_session.device_token_cleanup_failed', {
      userId,
      sessionId,
      error: error instanceof Error ? error.message : String(error),
    })
  }
}

async function revokeSessionForRefreshTokenReuse(refreshTokenHash: string) {
  const session = await AuthSession.findOneAndUpdate(
    {
      refresh_token_history_hashes: refreshTokenHash,
      revoked_at: { $exists: false },
      expires_at: { $gt: new Date() },
    },
    {
      $set: {
        revoked_at: new Date(),
        revoked_reason: AuthSessionRevocationReason.REFRESH_TOKEN_REUSE,
      },
    },
    { new: true },
  )
  if (session) {
    await bestEffortCleanupSessionSideEffects(String(session.user_id), String(session._id))
  }
  return session
}

export const getSessionExpiry = (timeoutMinutes: number) =>
  new Date(Date.now() + timeoutMinutes * 60 * 1000)

export const getRefreshTokenExpiry = () =>
  new Date(Date.now() + config.refreshTokenExpiryDays * 24 * 60 * 60 * 1000)

async function loadEligibleSessionUser(
  userId: mongoose.Types.ObjectId | string,
  userType: UserType,
  expectedSecurityVersion: number,
  includeTimeout: boolean,
): Promise<{ securityVersion: number; timeoutMinutes?: number } | null> {
  const userIdStr = String(userId)
  if (!mongoose.Types.ObjectId.isValid(userIdStr)) return null

  const svMatch = expectedSecurityVersion === 0
    ? { $or: [{ security_version: 0 }, { security_version: { $exists: false } }] }
    : { security_version: expectedSecurityVersion }

  const pipeline: mongoose.PipelineStage[] = [
    {
      $match: {
        _id: new mongoose.Types.ObjectId(userIdStr),
        user_type: userType,
        is_active: true,
        ...svMatch,
      },
    },
    {
      $project: {
        security_version: 1,
        _safe_profile_id: {
          $cond: [{ $eq: [{ $type: '$profile_id' }, 'objectId'] }, '$profile_id', null],
        },
      },
    },
    ...buildHospitalAccessLookupStages(userType),
    ...(includeTimeout ? [{
      $lookup: {
        from: SystemConfig.collection.name,
        pipeline: [
          { $match: { is_active: true } },
          { $project: { _id: 0, session_timeout_minutes: 1 } },
          { $limit: 1 },
        ],
        as: 'systemConfig',
      },
    }] : []),
    { $project: { _safe_profile_id: 0 } },
  ]

  const [row] = await User.aggregate<{
    security_version?: number
    hospitalAccess?: HospitalAccessLookupDoc[]
    systemConfig?: Array<{ session_timeout_minutes?: number }>
  }>(pipeline)

  if (!row) return null
  if (!interpretHospitalAccessLookup(userType, row.hospitalAccess).allowed) return null

  const rawTimeout = row.systemConfig?.[0]?.session_timeout_minutes
  const timeoutMinutes = typeof rawTimeout === 'number' && Number.isFinite(rawTimeout) && rawTimeout >= 1
    ? rawTimeout
    : undefined

  return {
    securityVersion: Number(row.security_version || 0),
    timeoutMinutes,
  }
}

export const createAuthSession = async ({
  user,
  ipAddress,
  userAgent,
}: {
  user: { _id: mongoose.Types.ObjectId | string; user_type: UserType | string; security_version?: number }
  ipAddress?: string
  userAgent?: string | string[]
}) => {
  const normalizedUserType = user.user_type as UserType
  const expectedSecurityVersion = Number(user.security_version || 0)
  const preCheck = await loadEligibleSessionUser(user._id, normalizedUserType, expectedSecurityVersion, true)
  if (!preCheck) return null
  const securityVersion = preCheck.securityVersion

  const accessTokenId = crypto.randomUUID()
  const refreshToken = crypto.randomBytes(REFRESH_TOKEN_BYTES).toString('base64url')
  const timeoutMinutes = preCheck.timeoutMinutes ?? await getSessionTimeoutMinutes()
  const accessExpiresAt = getSessionExpiry(timeoutMinutes)
  const refreshExpiresAt = getRefreshTokenExpiry()

  const session = await AuthSession.create({
    user_id: user._id,
    user_type: normalizedUserType,
    security_version: securityVersion,
    access_token_id: accessTokenId,
    refresh_token_hash: hashRefreshToken(refreshToken),
    expires_at: refreshExpiresAt,
    access_expires_at: accessExpiresAt,
    ip_address: ipAddress,
    user_agent: Array.isArray(userAgent) ? userAgent.join(', ') : userAgent,
  })

  // Session persistence and tenant lifecycle are separate documents. Recheck
  // after persistence: a suspension that began before creation is caught here;
  // one that begins afterward will observe this row in its revocation scan.
  const postCheck = await loadEligibleSessionUser(user._id, normalizedUserType, securityVersion, false)
  if (!postCheck) {
    await AuthSession.updateOne(
      { _id: session._id, revoked_at: { $exists: false } },
      { $set: { revoked_at: new Date(), revoked_reason: AuthSessionRevocationReason.ACCOUNT_DISABLED } },
    )
    return null
  }

  const accessToken = generateToken({
    user_id: user._id.toString(),
    user_type: user.user_type as UserType,
    session_id: session._id.toString(),
    token_id: accessTokenId,
  // Session validation is authoritative and checked on every request. Keep the
  // JWT valid for the largest allowed session duration so increasing the admin
  // setting can extend an existing session immediately as well.
  }, SESSION_ACCESS_TOKEN_LIFETIME_SECONDS)

  return {
    token: accessToken,
    refresh_token: refreshToken,
    session: {
      session_id: session._id.toString(),
      refresh_expires_at: refreshExpiresAt,
    },
  }
}

export const touchSessionLastUsedAt = (sessionId: mongoose.Types.ObjectId | string) => {
  // Telemetry only — never fail authentication because last_used_at cannot
  // be persisted (transient write pressure, disk issues, etc.).
  void AuthSession.updateOne(
    { _id: sessionId },
    { $set: { last_used_at: new Date() } },
  ).catch((error) => {
    // Avoid logging raw session ids or DB error messages (CWE-532).
    const sessionIdHash = crypto
      .createHash('sha256')
      .update(String(sessionId))
      .digest('hex')
      .slice(0, 12)
    const mongoCode =
      error && typeof error === 'object' && 'code' in error
        ? Number((error as { code?: unknown }).code)
        : undefined
    logger.warn('auth_session.last_used_at_update_failed', {
      sessionIdHash,
      errorClass:
        typeof mongoCode === 'number' && Number.isFinite(mongoCode)
          ? `mongo_code_${mongoCode}`
          : error instanceof Error
            ? error.name || 'Error'
            : 'UnknownError',
    })
  })
}

export const findActiveSessionForAccessToken = async ({
  sessionId,
  tokenId,
  userId,
  userType,
  securityVersion,
}: {
  sessionId?: string
  tokenId?: string
  userId: string
  userType: UserType
  securityVersion: number
}) => {
  if (!sessionId || !tokenId || !mongoose.Types.ObjectId.isValid(sessionId)) {
    return null
  }

  const now = new Date()
  const session = await AuthSession.findOne({
    _id: sessionId,
    access_token_id: tokenId,
    user_id: userId,
    user_type: userType,
    revoked_at: { $exists: false },
    expires_at: { $gt: now },
    $and: [
      { $or: [
        { access_expires_at: { $gt: now } },
        { access_expires_at: { $exists: false } },
      ] },
      securityVersion === 0
        ? { $or: [{ security_version: 0 }, { security_version: { $exists: false } }] }
        : { security_version: securityVersion },
    ],
  })
    .select('_id user_id user_type security_version access_token_id expires_at access_expires_at revoked_at last_used_at')
    .lean()

  if (session) {
    touchSessionLastUsedAt(session._id)
  }

  return session
}

export const refreshAuthSession = async ({
  refreshToken,
  ipAddress,
  userAgent,
}: {
  refreshToken: string
  ipAddress?: string
  userAgent?: string | string[]
}) => {
  const refreshTokenHash = hashRefreshToken(refreshToken)
  const now = new Date()
  const [sessionRow] = await AuthSession.aggregate<{
    _id: mongoose.Types.ObjectId
    user_id: mongoose.Types.ObjectId
    user_type: UserType | string
    security_version?: number
    expires_at: Date
    user?: Array<{
      _id: mongoose.Types.ObjectId
      is_active?: boolean
      user_type?: UserType | string
      profile_id?: mongoose.Types.ObjectId
      security_version?: number
    }>
    systemConfig?: Array<{ session_timeout_minutes?: number }>
  }>([
    {
      $match: {
        refresh_token_hash: refreshTokenHash,
        revoked_at: { $exists: false },
        expires_at: { $gt: now },
      },
    },
    { $project: { _id: 1, user_id: 1, user_type: 1, security_version: 1, expires_at: 1 } },
    {
      $lookup: {
        from: User.collection.name,
        localField: 'user_id',
        foreignField: '_id',
        pipeline: [{ $project: { is_active: 1, user_type: 1, profile_id: 1, security_version: 1 } }],
        as: 'user',
      },
    },
    {
      $lookup: {
        from: SystemConfig.collection.name,
        pipeline: [
          { $match: { is_active: true } },
          { $project: { _id: 0, session_timeout_minutes: 1 } },
          { $limit: 1 },
        ],
        as: 'systemConfig',
      },
    },
  ])

  if (!sessionRow) {
    // A token that was valid before rotation is evidence that the session
    // family may have been copied. Revoke the current family instead of merely
    // returning 401 and leaving the attacker's newer token usable.
    await revokeSessionForRefreshTokenReuse(refreshTokenHash)
    return null
  }

  const user = sessionRow.user?.[0]
  if (
    !user || !user.is_active || user.user_type !== sessionRow.user_type ||
    Number(user.security_version || 0) !== Number(sessionRow.security_version || 0) ||
    !await hasActiveHospitalAccess(user)
  ) {
    return null
  }

  const accessTokenId = crypto.randomUUID()
  const replacementRefreshToken = crypto.randomBytes(REFRESH_TOKEN_BYTES).toString('base64url')
  const replacementRefreshTokenHash = hashRefreshToken(replacementRefreshToken)
  const rawTimeout = sessionRow.systemConfig?.[0]?.session_timeout_minutes
  const timeoutMinutes = typeof rawTimeout === 'number' && Number.isFinite(rawTimeout) && rawTimeout >= 1
    ? rawTimeout
    : await getSessionTimeoutMinutes()
  const accessExpiresAt = new Date(Math.min(
    getSessionExpiry(timeoutMinutes).getTime(),
    new Date(sessionRow.expires_at).getTime(),
  ))
  const rotatedSession = await AuthSession.findOneAndUpdate(
    {
      _id: sessionRow._id,
      refresh_token_hash: refreshTokenHash,
      revoked_at: { $exists: false },
      expires_at: { $gt: new Date() },
      ...(Number(user.security_version || 0) === 0
        ? { $or: [{ security_version: 0 }, { security_version: { $exists: false } }] }
        : { security_version: Number(user.security_version || 0) }),
    },
    {
      $set: {
        access_token_id: accessTokenId,
        refresh_token_hash: replacementRefreshTokenHash,
        access_expires_at: accessExpiresAt,
        last_used_at: new Date(),
        ip_address: ipAddress,
        user_agent: Array.isArray(userAgent) ? userAgent.join(', ') : userAgent,
      },
      $push: {
        refresh_token_history_hashes: {
          $each: [refreshTokenHash],
          $slice: -100,
        },
      },
    },
    { new: true }
  )

  if (!rotatedSession) {
    await revokeSessionForRefreshTokenReuse(refreshTokenHash)
    return null
  }

  const accessToken = generateToken({
    user_id: rotatedSession.user_id.toString(),
    user_type: rotatedSession.user_type as UserType,
    session_id: rotatedSession._id.toString(),
    token_id: accessTokenId,
  }, SESSION_ACCESS_TOKEN_LIFETIME_SECONDS)

  return {
    token: accessToken,
    refresh_token: replacementRefreshToken,
    session: {
      session_id: rotatedSession._id.toString(),
      refresh_expires_at: rotatedSession.expires_at,
    },
  }
}

export const revokeAuthSessionByRefreshToken = async (
  refreshToken: string,
  reason: AuthSessionRevocationReason = AuthSessionRevocationReason.USER_REVOKED
) => {
  const session = await AuthSession.findOne({
    refresh_token_hash: hashRefreshToken(refreshToken),
    revoked_at: { $exists: false },
  })

  if (!session) {
    return null
  }

  session.revoked_at = new Date()
  session.revoked_reason = reason
  await session.save()
  await bestEffortCleanupSessionSideEffects(String(session.user_id), String(session._id))
  return session
}

export const revokeAuthSessionById = async (
  sessionId: string | undefined,
  reason: AuthSessionRevocationReason = AuthSessionRevocationReason.LOGOUT
) => {
  if (!sessionId || !mongoose.Types.ObjectId.isValid(sessionId)) {
    return null
  }

  const session = await AuthSession.findOneAndUpdate(
    {
      _id: sessionId,
      revoked_at: { $exists: false },
    },
    {
      $set: {
        revoked_at: new Date(),
        revoked_reason: reason,
      },
    },
    { new: true }
  )
  if (session) {
    await bestEffortCleanupSessionSideEffects(String(session.user_id), String(session._id))
  }
  return session
}

export const listOwnAuthSessions = async (userId: string) => {
  return AuthSession.find({
    user_id: userId,
    revoked_at: { $exists: false },
    expires_at: { $gt: new Date() },
  }).select('_id createdAt last_used_at expires_at access_expires_at ip_address user_agent')
    .sort({ last_used_at: -1 }).limit(100).lean()
}

export const revokeOwnAuthSession = async (userId: string, sessionId: string) => {
  if (!mongoose.Types.ObjectId.isValid(sessionId)) return null
  const session = await AuthSession.findOneAndUpdate({
    _id: sessionId,
    user_id: userId,
    revoked_at: { $exists: false },
    expires_at: { $gt: new Date() },
  }, { $set: {
    revoked_at: new Date(),
    revoked_reason: AuthSessionRevocationReason.USER_REVOKED,
  } }, { new: true })
  if (session) {
    await bestEffortCleanupSessionSideEffects(userId, sessionId)
  }
  return session
}

export const revokeActiveAuthSessionsForUser = async (
  userId: string,
  reason: AuthSessionRevocationReason = AuthSessionRevocationReason.USER_REVOKED
) => {
  if (!mongoose.Types.ObjectId.isValid(userId)) {
    return { modifiedCount: 0 }
  }

  const result = await AuthSession.updateMany(
    {
      user_id: userId,
      revoked_at: { $exists: false },
      expires_at: { $gt: new Date() },
    },
    {
      $set: {
        revoked_at: new Date(),
        revoked_reason: reason,
      },
    }
  )
  await bestEffortCleanupSessionSideEffects(userId)
  return result
}

/**
 * Password/MFA changes first bump User.security_version atomically with the
 * credential. Physical revocation is cleanup; failure cannot revive old
 * sessions and must not turn a completed credential change into ambiguity.
 */
export const bestEffortRevokeSessionsAfterSecurityVersionBump = async (
  userId: string,
  reason: AuthSessionRevocationReason,
) => {
  try {
    const result = await revokeActiveAuthSessionsForUser(userId, reason)
    return { modifiedCount: result.modifiedCount || 0, cleanupCompleted: true }
  } catch (error) {
    logger.error('auth_session.revocation_cleanup_failed', {
      userId,
      reason,
      error: error instanceof Error ? error.message : String(error),
    })
    return { modifiedCount: 0, cleanupCompleted: false }
  }
}

export const revokeActiveAuthSessionsForUsers = async (
  userIds: Array<string | mongoose.Types.ObjectId>,
  reason: AuthSessionRevocationReason = AuthSessionRevocationReason.USER_REVOKED
) => {
  const validUserIds = userIds.filter(id => mongoose.Types.ObjectId.isValid(String(id)))
  if (!validUserIds.length) return { modifiedCount: 0 }

  const result = await AuthSession.updateMany(
    {
      user_id: { $in: validUserIds },
      revoked_at: { $exists: false },
      expires_at: { $gt: new Date() },
    },
    {
      $set: {
        revoked_at: new Date(),
        revoked_reason: reason,
      },
    }
  )
  for (const userId of validUserIds) {
    closeUserStreams(String(userId))
  }
  try {
    await deactivateAllDeviceTokensForUsers(validUserIds)
  } catch (error) {
    logger.warn('auth_session.bulk_device_token_cleanup_failed', {
      userCount: validUserIds.length,
      error: error instanceof Error ? error.message : String(error),
    })
  }
  return result
}
