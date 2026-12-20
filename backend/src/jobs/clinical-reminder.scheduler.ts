import { randomUUID } from 'crypto'
import { getServerCopy } from '@alias/services/presentation-copy.service'
import Notification, { NotificationPriority, NotificationType } from '@alias/models/notification.model'
import PatientProfile from '@alias/models/patientprofile.model'
import DoctorProfile from '@alias/models/doctorprofile.model'
import User from '@alias/models/user.model'
import Hospital, { HospitalStatus } from '@alias/models/hospital.model'
import { config } from '@alias/config'
import { ensureRedisConnected, getRedisClient, isRedisConfigured } from '@alias/config/redis'
import { cancelNotificationPush, enqueueNotificationPush } from '@alias/services/notification-delivery.service'
import { publishClinicalNotificationToUser } from '@alias/services/realtime-notification.service'
import logger from '@alias/utils/logger'
import { isFeatureEnabled } from '@alias/services/config.service'
import { hasActiveClinicalHospitalAccess } from '@alias/services/hospital-access.service'
import { endOfLocalClinicalDay, endOfLocalClinicalDateKey } from '@alias/services/notification-validity.service'

type ReminderResult = { created: number; skipped: number; failed: number }

const BATCH_SIZE = 100
const NOTIFICATION_TTL_MS = 90 * 24 * 60 * 60 * 1000
const SCHEDULER_LOCK_TTL_MS = 10 * 60 * 1000
const RELEASE_LOCK_LUA = `
if redis.call("get", KEYS[1]) == ARGV[1] then
  return redis.call("del", KEYS[1])
else
  return 0
end
`
const WEEKDAYS = ['sunday', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'] as const

export function utcDateKey(value: Date | string | null | undefined): string | null {
  if (!value) return null
  const d = value instanceof Date ? value : new Date(value)
  return Number.isFinite(d.getTime()) ? d.toISOString().slice(0, 10) : null
}

/**
 * Acquire a best-effort distributed Redis lock for scheduled passes.
 * Falls back gracefully to local-only execution when Redis is not configured or unavailable.
 * Returns null only when Redis is available and another replica already holds the lock.
 */
export async function acquireDistributedSchedulerLock(
  lockKey: string,
  ttlMs = SCHEDULER_LOCK_TTL_MS,
): Promise<{ release: () => Promise<void> } | null> {
  if (!isRedisConfigured()) {
    return { release: async () => undefined }
  }
  const client = getRedisClient()
  if (!client || !(await ensureRedisConnected(client))) {
    return { release: async () => undefined }
  }
  const token = randomUUID()
  try {
    const acquired = await client.set(lockKey, token, 'PX', ttlMs, 'NX')
    if (acquired !== 'OK') {
      return null
    }
    return {
      release: async () => {
        try {
          await client.eval(RELEASE_LOCK_LUA, 1, lockKey, token)
        } catch (error) {
          logger.warn('[SchedulerLock] Failed to release distributed lock', {
            lockKey,
            error: error instanceof Error ? error.message : String(error),
          })
        }
      },
    }
  } catch (error) {
    logger.warn('[SchedulerLock] Redis lock error; falling back to local execution', {
      lockKey,
      error: error instanceof Error ? error.message : String(error),
    })
    return { release: async () => undefined }
  }
}

function localDateKey(date: Date): string {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: config.dosageReminderTimezone, year: 'numeric', month: '2-digit', day: '2-digit',
  }).formatToParts(date)
  const part = (type: Intl.DateTimeFormatPartTypes) => parts.find((item) => item.type === type)?.value ?? ''
  return `${part('year')}-${part('month')}-${part('day')}`
}

async function createReminder(input: {
  userId: string
  key: string
  type: NotificationType
  title: string
  message: string
  data: Record<string, string>
  deliveryValidUntil: Date
  expiresAt: Date
}): Promise<boolean> {
  const recipientEligible = async () => {
    if (!await isFeatureEnabled('notifications_enabled')) return false
    const user = await User.findById(input.userId).select('is_active user_type profile_id').lean()
    if (!user?.is_active || !await hasActiveClinicalHospitalAccess(user)) return false
    return isFeatureEnabled('notifications_enabled')
  }

  let notification = await Notification.findOne({ reminder_key: input.key }).lean()
  if (notification) {
    // Re-running the pass repairs an outbox write that failed after the
    // in-app notification was safely persisted. Preserve the original
    // clinical deadline; a later scheduler pass must never extend stale work.
    if (!await recipientEligible()) return false
    await enqueueNotificationPush({
      notificationId: String(notification._id), userId: input.userId, title: input.title, body: input.message, data: input.data,
      deliveryValidUntil: notification.delivery_valid_until ?? input.deliveryValidUntil,
    })
    return false
  }
  if (!await recipientEligible()) return false
  try {
    const created = await Notification.create({
      user_id: input.userId,
      type: input.type,
      priority: NotificationPriority.HIGH,
      title: input.title,
      message: input.message,
      data: input.data,
      reminder_key: input.key,
      push_delivery_required: true,
      delivery_valid_until: input.deliveryValidUntil,
      expires_at: input.expiresAt,
    })
    notification = created.toObject()
  } catch (error: any) {
    if (error?.code === 11000) return false
    throw error
  }

  if (!await recipientEligible()) {
    await cancelNotificationPush(String(notification._id), 'recipient_became_ineligible')
    return false
  }
  await enqueueNotificationPush({
    notificationId: String(notification._id), userId: input.userId, title: input.title, body: input.message, data: input.data,
    deliveryValidUntil: input.deliveryValidUntil,
  })
  if (!await recipientEligible()) return true
  await publishClinicalNotificationToUser(input.userId, 'notification', {
    id: String(notification._id), title: input.title, message: input.message,
    type: input.type, priority: NotificationPriority.HIGH, is_read: false,
    created_at: notification.createdAt?.toISOString() ?? new Date().toISOString(), data: input.data,
  })
  return true
}

/** Daily INR/review reminders and missed-dose escalation. All reminders are idempotent per recipient and local day. */
export async function runClinicalReminderPass(now = new Date()): Promise<ReminderResult> {
  const result: ReminderResult = { created: 0, skipped: 0, failed: 0 }
  const lock = await acquireDistributedSchedulerLock('scheduler:lock:clinical_reminder')
  if (!lock) {
    logger.info('[ClinicalReminder] Another replica holds the clinical reminder lock; skipping pass')
    return result
  }

  try {
    if (!await isFeatureEnabled('notifications_enabled')) return result
    const copy = await getServerCopy()
    await Notification.init()
    const dueWindow = localDateKey(now)
    const todayUtc = new Date(`${dueWindow}T00:00:00.000Z`)
    const deliveryValidUntil = endOfLocalClinicalDay(now, config.dosageReminderTimezone)
    const expiresAt = new Date(now.getTime() + NOTIFICATION_TTL_MS)

    const inrCutoff = new Date(todayUtc)
    inrCutoff.setUTCDate(inrCutoff.getUTCDate() - config.inrReminderIntervalDays)
    const inrCutoffKey = inrCutoff.toISOString().slice(0, 10)

    const reviewHorizon = new Date(todayUtc)
    reviewHorizon.setUTCDate(reviewHorizon.getUTCDate() + config.nextReviewReminderLeadDays)
    const reviewHorizonKey = reviewHorizon.toISOString().slice(0, 10)

    const cursor = PatientProfile.find({ account_status: 'Active' })
      .select('_id hospital_id assigned_doctor_id medical_config.therapy_start_date medical_config.next_review_date medical_config.taken_doses weekly_dosage inr_history.test_date')
      .lean()
      .cursor({ batchSize: BATCH_SIZE })

    const processBatch = async (batch: any[]) => {
      if (batch.length === 0) return

      const hospitalIds = [...new Set(batch.map((p) => p.hospital_id).filter(Boolean).map(String))]
      const profileIds = batch.map((p) => p._id)
      const assignedDoctorIds = [...new Set(batch.map((p) => p.assigned_doctor_id).filter(Boolean).map(String))]

      const [activeHospitals, activePatientUsers, activeDoctorUsers] = await Promise.all([
        hospitalIds.length > 0
          ? Hospital.find({
              _id: { $in: hospitalIds },
              status: HospitalStatus.ACTIVE,
              accepting_assignments: { $ne: false },
              lifecycle_state: { $in: ['STABLE', null] },
            })
              .select('_id')
              .lean()
          : Promise.resolve([]),
        User.find({
          profile_id: { $in: profileIds },
          user_type: 'PATIENT',
          is_active: true,
        })
          .select('_id profile_id user_type is_active preferred_locale login_id')
          .lean(),
        assignedDoctorIds.length > 0
          ? User.find({
              user_type: 'DOCTOR',
              is_active: true,
              $or: [
                { _id: { $in: assignedDoctorIds } },
                { profile_id: { $in: assignedDoctorIds } },
              ],
            })
              .select('_id profile_id user_type is_active preferred_locale')
              .lean()
          : Promise.resolve([]),
      ])

      const doctorProfileIds = [...new Set(activeDoctorUsers.map((d) => d.profile_id).filter(Boolean).map(String))]
      const doctorProfiles = doctorProfileIds.length > 0
        ? await DoctorProfile.find({ _id: { $in: doctorProfileIds } }).select('_id hospital_id').lean()
        : []

      const activeHospitalIds = new Set(activeHospitals.map((h) => String(h._id)))
      const patientUserByProfileId = new Map(activePatientUsers.map((u) => [String(u.profile_id), u]))
      const doctorProfileById = new Map(doctorProfiles.map((dp) => [String(dp._id), dp]))
      const doctorByLookupId = new Map<string, (typeof activeDoctorUsers)[number]>()
      for (const docUser of activeDoctorUsers) {
        doctorByLookupId.set(String(docUser._id), docUser)
        if (docUser.profile_id) {
          doctorByLookupId.set(String(docUser.profile_id), docUser)
        }
      }

      for (const patient of batch) {
        try {
          if (!patient.hospital_id || !activeHospitalIds.has(String(patient.hospital_id))) continue
          const patientUser = patientUserByProfileId.get(String(patient._id))
          if (!patientUser) continue

          const patientId = String(patient._id)
          const patientUserId = String(patientUser._id)
          const patientHospitalId = String(patient.hospital_id)

          const therapyStartKey = utcDateKey(patient.medical_config?.therapy_start_date)
          if (therapyStartKey && therapyStartKey > dueWindow) continue

          const history = [...(patient.inr_history ?? [])].sort((a: any, b: any) => +new Date(b.test_date) - +new Date(a.test_date))
          const lastInr = history[0]?.test_date ?? patient.medical_config?.therapy_start_date
          const lastInrKey = utcDateKey(lastInr)
          if (lastInrKey && lastInrKey <= inrCutoffKey) {
            const created = await createReminder({
              userId: patientUserId, key: `inr:${patientUserId}:${dueWindow}`, type: NotificationType.INR_REMINDER,
              title: copy('notification.inr.title', {}, patientUser.preferred_locale), message: copy('notification.inr.message', {}, patientUser.preferred_locale),
              data: { route: 'patient-update-inr', patientId, reminderType: 'inr', template_key: 'inr', dueWindow },
              deliveryValidUntil,
              expiresAt,
            })
            created ? result.created++ : result.skipped++
          }

          const reviewDateKey = utcDateKey(patient.medical_config?.next_review_date)
          if (reviewDateKey && reviewDateKey >= dueWindow && reviewDateKey <= reviewHorizonKey) {
            const created = await createReminder({
              userId: patientUserId, key: `review:${patientUserId}:${reviewDateKey}`, type: NotificationType.APPOINTMENT_REMINDER,
              title: copy('notification.review.title', {}, patientUser.preferred_locale), message: copy('notification.review.message', { date: reviewDateKey }, patientUser.preferred_locale),
              data: { route: 'patient-details', patientId, reminderType: 'review', template_key: 'review', date: reviewDateKey, dueWindow },
              // Appointment reminders remain clinically relevant throughout the
              // review date, not merely on the first lead-window scheduler day.
              deliveryValidUntil: endOfLocalClinicalDateKey(reviewDateKey, config.dosageReminderTimezone),
              expiresAt,
            })
            created ? result.created++ : result.skipped++
          }

          // Skip missed-dose escalation when therapy_start_date is absent
          // (matching doctor-attention.service.ts where unstarted therapy is 'unknown').
          if (therapyStartKey) {
            const taken = new Set(
              (patient.medical_config?.taken_doses ?? [])
                .map((d: any) => utcDateKey(d))
                .filter((k: string | null): k is string => Boolean(k)),
            )
            const missed = [...Array(config.missedDoseEscalationWindowDays)].filter((_, index) => {
              const day = new Date(todayUtc)
              day.setUTCDate(day.getUTCDate() - index - 1)
              const dayStr = day.toISOString().slice(0, 10)
              if (dayStr < therapyStartKey) return false
              const weekday = WEEKDAYS[day.getUTCDay()]!
              return Number((patient.weekly_dosage as any)?.[weekday] ?? 0) > 0 && !taken.has(dayStr)
            }).length
            if (missed >= config.missedDoseEscalationThreshold) {
              const recipients = [patientUserId]
              if (patient.assigned_doctor_id) {
                // Current patient creation/reassignment flows store the doctor User._id.
                // Keep the profile lookup while legacy records are migrated.
                const doctor = doctorByLookupId.get(String(patient.assigned_doctor_id))
                if (doctor) {
                  const doctorProfile = doctor.profile_id ? doctorProfileById.get(String(doctor.profile_id)) : undefined
                  const doctorHospitalId = doctorProfile?.hospital_id ? String(doctorProfile.hospital_id) : undefined
                  // Never disclose a patient's adherence/name to a doctor in another
                  // tenant, even if legacy/corrupt assignment data points there.
                  if (doctorHospitalId && doctorHospitalId === patientHospitalId && activeHospitalIds.has(doctorHospitalId)) {
                    recipients.push(String(doctor._id))
                  }
                }
              }
              for (const userId of recipients) {
                const language = userId === patientUserId
                  ? patientUser.preferred_locale : doctorByLookupId.get(userId)?.preferred_locale
                // Avoid patient names in notification copy that may also reach push providers.
                // In-app record stays informative without PHI; FCM body is generic at send time.
                const created = await createReminder({
                  userId, key: `missed-dose:${userId}:${patientId}:${dueWindow}`, type: NotificationType.CRITICAL_ALERT,
                  title: copy('notification.missed.title', {}, language),
                  message: userId === patientUserId
                    ? copy('notification.missed.patient', { count: missed, days: config.missedDoseEscalationWindowDays }, language)
                    : copy('notification.missed.doctor', { count: missed, days: config.missedDoseEscalationWindowDays }, language),
                  data: {
                    route: userId === patientUserId ? 'patient-take-dosage' : 'doctor-dashboard',
                    patientId,
                    ...(userId !== patientUserId && patientUser.login_id
                      ? { patient_op: String(patientUser.login_id) }
                      : {}),
                    reminderType: 'missed-dose',
                    dueWindow,
                    template_key: userId === patientUserId ? 'missed.patient' : 'missed.doctor',
                    count: String(missed),
                    days: String(config.missedDoseEscalationWindowDays),
                  },
                  deliveryValidUntil,
                  expiresAt,
                })
                created ? result.created++ : result.skipped++
              }
            }
          }
        } catch (error) {
          result.failed++
          logger.error('clinical_reminder.failed', { patientId: String(patient._id), error: error instanceof Error ? error.message : String(error) })
        }
      }
    }

    let batch: any[] = []
    for await (const patient of cursor) {
      batch.push(patient)
      if (batch.length >= BATCH_SIZE) {
        await processBatch(batch)
        batch = []
      }
    }
    if (batch.length > 0) {
      await processBatch(batch)
    }
  } finally {
    await lock.release()
  }

  return result
}
