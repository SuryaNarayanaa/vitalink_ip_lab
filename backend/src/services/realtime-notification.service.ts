import crypto from 'crypto'
import type { Request, Response } from 'express'
import { config } from '@alias/config'
import User from '@alias/models/user.model'
import { hasActiveClinicalHospitalAccess, hasActiveHospitalAccess } from '@alias/services/hospital-access.service'
import { isFeatureEnabled } from '@alias/services/config.service'
import { ensureRedisConnected, getRedisClient, getRedisSubscriber, isRedisConfigured } from '@alias/config/redis'
import logger from '@alias/utils/logger'
import { UserType } from '@alias/validators'

export type ClinicalPublishOptions = {
  /** When set, the recipient must still hold this role at both eligibility checks. */
  requireUserType?: UserType
}

type StreamEnvelope = {
  event: string
  data: unknown
  /** Publishing process id — subscribers ignore their own publishes to avoid double-delivery. */
  origin?: string
  /** Control message for cross-replica stream lifecycle coordination. */
  control?: 'close_streams'
  sessionId?: string
}

type StreamMeta = {
  res: Response
  ip: string
  sessionId?: string
  securityVersion?: number
  expiresAt?: Date
  cleanup: () => void
}

const userStreams = new Map<string, Set<StreamMeta>>()
const ipConnectionCounts = new Map<string, number>()

export const MAX_STREAMS_PER_USER = 3
export const MAX_STREAMS_PER_IP = config.maxStreamsPerIp

const CHANNEL_PREFIX = 'vitalink:notifications:'
/** Stable for the process lifetime so Redis echoes of local publishes are dropped. */
const INSTANCE_ID = crypto.randomUUID()

let pubSubInitialized = false
/** Single-flight guard so concurrent stream registrations share one subscribe. */
let pubSubInitPromise: Promise<void> | null = null

const toJson = (value: unknown) => JSON.stringify(value)

const waitForDrain = (res: Response): Promise<boolean> => new Promise((resolve) => {
  if (res.writableEnded || res.destroyed) {
    resolve(false)
    return
  }
  const onDrain = () => {
    cleanup()
    resolve(true)
  }
  const onClose = () => {
    cleanup()
    resolve(false)
  }
  const cleanup = () => {
    res.off('drain', onDrain)
    res.off('close', onClose)
    res.off('error', onClose)
  }
  res.once('drain', onDrain)
  res.once('close', onClose)
  res.once('error', onClose)
})

/** Write an SSE frame; when the socket buffers, wait for drain before continuing. */
const writeSseEvent = async (res: Response, envelope: StreamEnvelope): Promise<boolean> => {
  if (res.writableEnded || res.destroyed) return false
  const payload = `event: ${envelope.event}\ndata: ${toJson(envelope.data)}\n\n`
  const ok = res.write(payload)
  if (ok) return true
  return waitForDrain(res)
}

const writeSseComment = async (res: Response, comment: string): Promise<boolean> => {
  if (res.writableEnded || res.destroyed) return false
  const ok = res.write(`: ${comment}\n\n`)
  if (ok) return true
  return waitForDrain(res)
}

const removeClient = (userId: string, meta: StreamMeta) => {
  const streams = userStreams.get(userId)
  // Only decrement bookkeeping when this meta was still tracked, so duplicate
  // cleanup (close+error, write-fail+close, heartbeat) is a no-op.
  if (!streams || !streams.delete(meta)) return
  if (streams.size === 0) {
    userStreams.delete(userId)
  }
  const current = ipConnectionCounts.get(meta.ip) ?? 0
  if (current <= 1) ipConnectionCounts.delete(meta.ip)
  else ipConnectionCounts.set(meta.ip, current - 1)
}

const closeLocalUserStreams = (userId: string, sessionId?: string) => {
  const streams = userStreams.get(userId)
  if (!streams || streams.size === 0) return

  for (const meta of [...streams]) {
    if (sessionId && meta.sessionId !== sessionId) continue
    meta.cleanup()
    if (!meta.res.writableEnded && !meta.res.destroyed) {
      meta.res.end()
    }
  }
}

/**
 * Close active SSE streams for a user (optionally scoped to a single sessionId).
 * Broadcasts a control message over Redis pub/sub when configured so streams on
 * sibling replicas are evicted as well.
 */
export function closeUserStreams(userId: string, sessionId?: string) {
  closeLocalUserStreams(userId, sessionId)

  if (!isRedisConfigured()) return
  void (async () => {
    const client = getRedisClient()
    if (!client || !(await ensureRedisConnected(client))) return
    try {
      await client.publish(
        `${CHANNEL_PREFIX}${userId}`,
        JSON.stringify({
          event: '__control__',
          data: null,
          control: 'close_streams',
          sessionId,
          origin: INSTANCE_ID,
        } satisfies StreamEnvelope),
      )
    } catch (error) {
      logger.warn('realtime.close_streams_publish_failed', {
        error: error instanceof Error ? error.message : String(error),
      })
    }
  })()
}

/** Returns true if a local SSE stream is open or Redis fan-out may reach another replica. */
export function hasOpenNotificationStream(userId: string): boolean {
  if (isRedisConfigured()) return true
  const streams = userStreams.get(userId)
  return Boolean(streams && streams.size > 0)
}

const deliverLocally = (userId: string, event: string, data: unknown) => {
  const streams = userStreams.get(userId)
  if (!streams || streams.size === 0) return

  for (const meta of [...streams]) {
    if (meta.res.writableEnded || meta.res.destroyed) {
      meta.cleanup()
      continue
    }

    void writeSseEvent(meta.res, { event, data }).then((ok) => {
      if (!ok) meta.cleanup()
    }).catch(() => {
      meta.cleanup()
    })
  }
}

/** Clears subscription bookkeeping so a later ensurePubSub() can resubscribe. */
function markPubSubDisconnected(reason: string) {
  pubSubInitialized = false
  pubSubInitPromise = null
  logger.warn('realtime.pubsub_disconnected', { reason })
}

async function ensurePubSub(): Promise<void> {
  if (pubSubInitialized || !isRedisConfigured()) return
  if (pubSubInitPromise) return pubSubInitPromise

  pubSubInitPromise = (async () => {
    const sub = getRedisSubscriber()
    if (!sub || !(await ensureRedisConnected(sub))) return

    const onMessage = (_pattern: string, channel: string, message: string) => {
      if (!channel.startsWith(CHANNEL_PREFIX)) return
      const userId = channel.slice(CHANNEL_PREFIX.length)
      if (!userId) return
      try {
        const parsed = JSON.parse(message) as StreamEnvelope
        // Local clients were already handled by publishNotificationToUser / closeUserStreams.
        // Only apply messages that originated on other replicas.
        if (parsed.origin && parsed.origin === INSTANCE_ID) return
        if (parsed.control === 'close_streams') {
          closeLocalUserStreams(userId, parsed.sessionId)
          return
        }
        if (!parsed?.event) return
        deliverLocally(userId, parsed.event, parsed.data)
      } catch {
        // Ignore malformed broker payloads
      }
    }

    const onTerminalDisconnect = () => {
      sub.off('pmessage', onMessage)
      sub.off('end', onTerminalDisconnect)
      sub.off('close', onTerminalDisconnect)
      markPubSubDisconnected('subscriber_end')
    }

    try {
      // Register the handler before psubscribe so early messages are not dropped.
      sub.on('pmessage', onMessage)
      // After reconnect exhaustion the socket ends; allow a later resubscribe.
      sub.on('end', onTerminalDisconnect)
      sub.on('close', onTerminalDisconnect)
      await sub.psubscribe(`${CHANNEL_PREFIX}*`)
      pubSubInitialized = true
      logger.info('realtime.pubsub_subscribed')
    } catch (error) {
      sub.off('pmessage', onMessage)
      sub.off('end', onTerminalDisconnect)
      sub.off('close', onTerminalDisconnect)
      logger.warn('realtime.pubsub_subscribe_failed', {
        error: error instanceof Error ? error.message : String(error),
      })
    }
  })().finally(() => {
    // Clear in-flight state so a failed attempt can be retried later.
    if (!pubSubInitialized) pubSubInitPromise = null
  })

  return pubSubInitPromise
}

/** Awaitable entrypoint used by stream registration and recovery tests. */
export async function ensureRealtimePubSub(): Promise<void> {
  return ensurePubSub()
}

/** Test-only: simulate subscriber death after a successful subscribe. */
export function __resetPubSubStateForTests() {
  markPubSubDisconnected('test_reset')
}

/** Test-only: whether fan-out subscription is currently considered live. */
export function __isPubSubInitializedForTests() {
  return pubSubInitialized
}

export type RegisterStreamOptions = {
  ip?: string
  req?: Request
  sessionId?: string
  securityVersion?: number
  expiresAt?: Date
}

export type RegisterStreamResult =
  | { ok: true; cleanup: () => void }
  | { ok: false; reason: 'user_limit' | 'ip_limit' }

export function registerUserNotificationStream(
  userId: string,
  res: Response,
  options: RegisterStreamOptions = {},
): RegisterStreamResult {
  const ip = options.ip || 'unknown'
  const maxStreamsPerIp = config.maxStreamsPerIp ?? MAX_STREAMS_PER_IP

  const existingForUser = userStreams.get(userId)
  if (existingForUser && existingForUser.size >= MAX_STREAMS_PER_USER) {
    return { ok: false, reason: 'user_limit' }
  }
  const ipCount = ipConnectionCounts.get(ip) ?? 0
  if (ipCount >= maxStreamsPerIp) {
    return { ok: false, reason: 'ip_limit' }
  }

  const req = options.req ?? (res as Response & { req?: Request }).req
  req?.setTimeout?.(0)
  res.setTimeout?.(0)

  const streamAuthMeta = (req as (Request & {
    __streamAuthMeta?: { sessionId?: string; securityVersion?: number; expiresAt?: Date }
  }) | undefined)?.__streamAuthMeta
  const sessionId = options.sessionId ?? streamAuthMeta?.sessionId ?? req?.user?.session_id
  const securityVersion =
    options.securityVersion ??
    streamAuthMeta?.securityVersion ??
    (req?.authUser ? Number(req.authUser.security_version || 0) : undefined)
  const expiresAt = options.expiresAt ?? streamAuthMeta?.expiresAt

  res.setHeader('Content-Type', 'text/event-stream')
  res.setHeader('Cache-Control', 'no-cache, no-transform')
  res.setHeader('Connection', 'keep-alive')
  res.setHeader('X-Accel-Buffering', 'no')
  res.flushHeaders()

  let cleanedUp = false
  let heartbeat: ReturnType<typeof setInterval> | undefined

  const meta: StreamMeta = {
    res,
    ip,
    sessionId,
    securityVersion,
    expiresAt,
    cleanup: () => {
      if (cleanedUp) return
      cleanedUp = true
      if (heartbeat) clearInterval(heartbeat)
      res.off?.('close', meta.cleanup)
      res.off?.('error', meta.cleanup)
      removeClient(userId, meta)
    },
  }
  const cleanup = meta.cleanup

  const streams = existingForUser ?? new Set<StreamMeta>()
  streams.add(meta)
  userStreams.set(userId, streams)
  ipConnectionCounts.set(ip, ipCount + 1)

  heartbeat = setInterval(() => {
    if (res.writableEnded || res.destroyed) {
      cleanup()
      return
    }
    if (meta.expiresAt && meta.expiresAt.getTime() <= Date.now()) {
      cleanup()
      if (!res.writableEnded && !res.destroyed) {
        res.end()
      }
      return
    }
    void writeSseComment(res, 'ping').then((ok) => {
      if (!ok) cleanup()
    }).catch(() => {
      cleanup()
    })
  }, 25000)
  heartbeat.unref?.()

  res.on('close', cleanup)
  res.on('error', cleanup)

  const sendConnected = async () => {
    try {
      if (cleanedUp || res.writableEnded || res.destroyed) {
        cleanup()
        return
      }
      const ok = await writeSseEvent(res, {
        event: 'connected',
        data: { connected: true, timestamp: new Date().toISOString() },
      })
      if (!ok) cleanup()
    } catch {
      cleanup()
    }
  }

  if (isRedisConfigured() && !pubSubInitialized) {
    void ensureRealtimePubSub().then(() => sendConnected(), () => cleanup())
  } else {
    void sendConnected()
  }

  return { ok: true, cleanup }
}

export function publishNotificationToUser(userId: string, event: string, data: unknown) {
  // Always deliver to local process connections immediately.
  deliverLocally(userId, event, data)

  // Fan-out to other replicas via Redis when configured.
  // Include origin so this process's subscriber does not re-deliver the same event.
  if (!isRedisConfigured()) return
  void (async () => {
    const client = getRedisClient()
    if (!client || !(await ensureRedisConnected(client))) return
    try {
      await client.publish(
        `${CHANNEL_PREFIX}${userId}`,
        JSON.stringify({ event, data, origin: INSTANCE_ID } satisfies StreamEnvelope),
      )
    } catch (error) {
      logger.warn('realtime.publish_failed', {
        error: error instanceof Error ? error.message : String(error),
      })
    }
  })()
}

/** Final kill-switch gate for nonclinical/general realtime notifications. */
export async function publishGeneralNotificationToUser(userId: string, event: string, data: unknown) {
  if (!await isFeatureEnabled('notifications_enabled')) return false
  let user = await User.findById(userId).select('is_active user_type profile_id').lean()
  if (!user?.is_active || !await hasActiveHospitalAccess(user)) return false
  if (!await isFeatureEnabled('notifications_enabled')) return false
  // The feature read above is awaited. Refresh recipient state afterward so a
  // deactivation/suspension that wins during that read cannot leak to an
  // already-open stream. No awaited work remains before the SSE write.
  user = await User.findById(userId).select('is_active user_type profile_id').lean()
  if (!user?.is_active || !await hasActiveHospitalAccess(user)) return false
  publishNotificationToUser(userId, event, data)
  return true
}

const isClinicalRecipientEligible = async (
  user: { is_active?: boolean; user_type?: string; profile_id?: unknown } | null | undefined,
  options?: ClinicalPublishOptions,
) => {
  if (!user?.is_active) return false
  if (options?.requireUserType && user.user_type !== options.requireUserType) return false
  return hasActiveClinicalHospitalAccess(user)
}

/** Revalidate tenant state at the last boundary before clinical SSE disclosure. */
export async function publishClinicalNotificationToUser(
  userId: string,
  event: string,
  data: unknown,
  options?: ClinicalPublishOptions,
) {
  if (!await isFeatureEnabled('notifications_enabled')) return false
  let user = await User.findById(userId).select('is_active user_type profile_id').lean()
  if (!await isClinicalRecipientEligible(user, options)) return false
  // Final provider-independent kill-switch boundary. Eligibility includes
  // awaited profile/hospital reads, during which an operator may pause all
  // notification disclosure.
  if (!await isFeatureEnabled('notifications_enabled')) return false
  user = await User.findById(userId).select('is_active user_type profile_id').lean()
  if (!await isClinicalRecipientEligible(user, options)) return false
  publishNotificationToUser(userId, event, data)
  return true
}
