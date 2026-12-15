import { afterEach, describe, expect, it, jest } from '@jest/globals'
import mongoose from 'mongoose'
import { runDosageReminderPass } from '@alias/jobs/dosage.scheduler'
import { runClinicalReminderPass, utcDateKey } from '@alias/jobs/clinical-reminder.scheduler'
import PatientProfile from '@alias/models/patientprofile.model'
import User from '@alias/models/user.model'
import Hospital from '@alias/models/hospital.model'
import Notification from '@alias/models/notification.model'
import * as configService from '@alias/services/config.service'
import * as hospitalAccess from '@alias/services/hospital-access.service'
import * as presentationCopy from '@alias/services/presentation-copy.service'
import * as notificationDelivery from '@alias/services/notification-delivery.service'
import * as realtimeNotification from '@alias/services/realtime-notification.service'
import * as redisConfig from '@alias/config/redis'
import { config } from '@alias/config'

function makeAsyncCursor<T>(items: T[]) {
  return {
    async *[Symbol.asyncIterator]() {
      for (const item of items) {
        yield item
      }
    },
  }
}

describe('Dosage and Clinical Reminder Schedulers (unit)', () => {
  const originalTz = config.dosageReminderTimezone

  afterEach(() => {
    ;(config as any).dosageReminderTimezone = originalTz
    jest.restoreAllMocks()
  })

  it('utcDateKey extracts UTC calendar day and returns null for invalid dates', () => {
    expect(utcDateKey(new Date('2026-07-13T00:00:00.000Z'))).toBe('2026-07-13')
    expect(utcDateKey('invalid-date')).toBeNull()
    expect(utcDateKey(null)).toBeNull()
  })

  it('runDosageReminderPass skips patients who already logged a dose for dueWindow and sets expires_at', async () => {
    const hospitalId = new mongoose.Types.ObjectId()
    const takenPatientId = new mongoose.Types.ObjectId()
    const pendingPatientId = new mongoose.Types.ObjectId()
    const takenUserId = new mongoose.Types.ObjectId()
    const pendingUserId = new mongoose.Types.ObjectId()

    jest.spyOn(redisConfig, 'isRedisConfigured').mockReturnValue(false)
    jest.spyOn(configService, 'isFeatureEnabled').mockResolvedValue(true)
    jest.spyOn(presentationCopy, 'getServerCopy').mockResolvedValue(((key: string) => key) as any)
    jest.spyOn(Notification, 'init').mockResolvedValue(undefined as any)
    jest.spyOn(hospitalAccess, 'hasActiveClinicalHospitalAccess').mockResolvedValue(true)

    const patients = [
      {
        _id: takenPatientId,
        hospital_id: hospitalId,
        weekly_dosage: { monday: 5 },
        medical_config: {
          therapy_start_date: new Date('2026-07-01T00:00:00.000Z'),
          therapy_drug: 'Warfarin',
          taken_doses: [new Date('2026-07-13T00:00:00.000Z')],
        },
      },
      {
        _id: pendingPatientId,
        hospital_id: hospitalId,
        weekly_dosage: { monday: 5 },
        medical_config: {
          therapy_start_date: new Date('2026-07-01T00:00:00.000Z'),
          therapy_drug: 'Warfarin',
          taken_doses: [],
        },
      },
    ]

    jest.spyOn(PatientProfile, 'find').mockReturnValue({
      select: () => ({ lean: () => ({ cursor: () => makeAsyncCursor(patients) }) }),
    } as any)
    jest.spyOn(Hospital, 'find').mockReturnValue({
      select: () => ({ lean: async () => [{ _id: hospitalId }] }),
    } as any)
    jest.spyOn(User, 'find').mockReturnValue({
      select: () => ({
        lean: async () => [
          { _id: takenUserId, profile_id: takenPatientId, user_type: 'PATIENT', is_active: true },
          { _id: pendingUserId, profile_id: pendingPatientId, user_type: 'PATIENT', is_active: true },
        ],
      }),
    } as any)
    jest.spyOn(User, 'findById').mockReturnValue({
      select: () => ({ lean: async () => ({ _id: pendingUserId, user_type: 'PATIENT', is_active: true, profile_id: pendingPatientId }) }),
    } as any)
    jest.spyOn(Notification, 'findOne').mockReturnValue({ lean: async () => null } as any)

    const createdPayloads: any[] = []
    jest.spyOn(Notification, 'create').mockImplementation((async (doc: any) => {
      createdPayloads.push(doc)
      return { ...doc, _id: new mongoose.Types.ObjectId(), createdAt: new Date() }
    }) as any)

    const enqueue = jest.fn(async () => true)
    const publish = jest.fn(async () => true)

    // Use a negative-offset timezone (America/New_York) to verify UTC-midnight taken_doses
    // and therapy_start_date do NOT shift backwards by one day.
    ;(config as any).dosageReminderTimezone = 'America/New_York'
    const now = new Date('2026-07-13T14:00:00.000Z') // 10:00 AM EDT on Monday 2026-07-13

    const result = await runDosageReminderPass(now, enqueue, publish as any)

    expect(result).toEqual({ created: 1, skipped: 1, failed: 0 })
    expect(createdPayloads).toHaveLength(1)
    expect(String(createdPayloads[0].user_id)).toBe(String(pendingUserId))
    expect(createdPayloads[0].expires_at).toBeInstanceOf(Date)
    expect(createdPayloads[0].expires_at.getTime()).toBeGreaterThan(now.getTime())
  })

  it('runClinicalReminderPass skips missed-dose escalation when therapy_start_date is absent and respects UTC date-only keys in negative-offset timezones', async () => {
    const hospitalId = new mongoose.Types.ObjectId()
    const unstartedPatientId = new mongoose.Types.ObjectId()
    const reviewPatientId = new mongoose.Types.ObjectId()
    const unstartedUserId = new mongoose.Types.ObjectId()
    const reviewUserId = new mongoose.Types.ObjectId()

    jest.spyOn(redisConfig, 'isRedisConfigured').mockReturnValue(false)
    jest.spyOn(configService, 'isFeatureEnabled').mockResolvedValue(true)
    jest.spyOn(presentationCopy, 'getServerCopy').mockResolvedValue(((key: string) => key) as any)
    jest.spyOn(Notification, 'init').mockResolvedValue(undefined as any)
    jest.spyOn(hospitalAccess, 'hasActiveClinicalHospitalAccess').mockResolvedValue(true)
    jest.spyOn(notificationDelivery, 'enqueueNotificationPush').mockResolvedValue(true)
    jest.spyOn(realtimeNotification, 'publishClinicalNotificationToUser').mockResolvedValue(true)

    const patients = [
      {
        _id: unstartedPatientId,
        hospital_id: hospitalId,
        weekly_dosage: { monday: 5, tuesday: 5, wednesday: 5, thursday: 5, friday: 5, saturday: 5, sunday: 5 },
        medical_config: { taken_doses: [] }, // No therapy_start_date
        inr_history: [],
      },
      {
        _id: reviewPatientId,
        hospital_id: hospitalId,
        weekly_dosage: { monday: 0 },
        medical_config: {
          therapy_start_date: new Date('2026-07-10T00:00:00.000Z'),
          next_review_date: new Date('2026-07-13T00:00:00.000Z'), // Today in UTC date-only
          taken_doses: [],
        },
        inr_history: [{ test_date: new Date('2026-07-12T00:00:00.000Z') }],
      },
    ]

    jest.spyOn(PatientProfile, 'find').mockReturnValue({
      select: () => ({ lean: () => ({ cursor: () => makeAsyncCursor(patients) }) }),
    } as any)
    jest.spyOn(Hospital, 'find').mockReturnValue({
      select: () => ({ lean: async () => [{ _id: hospitalId }] }),
    } as any)
    jest.spyOn(User, 'find').mockReturnValue({
      select: () => ({
        lean: async () => [
          { _id: unstartedUserId, profile_id: unstartedPatientId, user_type: 'PATIENT', is_active: true },
          { _id: reviewUserId, profile_id: reviewPatientId, user_type: 'PATIENT', is_active: true },
        ],
      }),
    } as any)
    jest.spyOn(User, 'findById').mockReturnValue({
      select: () => ({ lean: async () => ({ _id: reviewUserId, user_type: 'PATIENT', is_active: true, profile_id: reviewPatientId }) }),
    } as any)
    jest.spyOn(Notification, 'findOne').mockReturnValue({ lean: async () => null } as any)

    const createdPayloads: any[] = []
    jest.spyOn(Notification, 'create').mockImplementation((async (doc: any) => {
      createdPayloads.push(doc)
      return { toObject: () => ({ ...doc, _id: new mongoose.Types.ObjectId(), createdAt: new Date() }) }
    }) as any)

    ;(config as any).dosageReminderTimezone = 'America/New_York'
    const now = new Date('2026-07-13T14:00:00.000Z') // 2026-07-13 local day

    const result = await runClinicalReminderPass(now)

    // Unstarted patient must NOT trigger missed-dose escalation; review patient triggers review reminder for 2026-07-13.
    expect(result).toEqual({ created: 1, skipped: 0, failed: 0 })
    expect(createdPayloads).toHaveLength(1)
    expect(createdPayloads[0].reminder_key).toBe(`review:${reviewUserId}:2026-07-13`)
    expect(createdPayloads[0].expires_at).toBeInstanceOf(Date)
  })

  it('skips pass when distributed Redis lock is already held by another replica', async () => {
    jest.spyOn(redisConfig, 'isRedisConfigured').mockReturnValue(true)
    const mockClient = {
      set: jest.fn(async () => null),
      eval: jest.fn(async () => 1),
    } as any
    jest.spyOn(redisConfig, 'getRedisClient').mockReturnValue(mockClient)
    jest.spyOn(redisConfig, 'ensureRedisConnected').mockResolvedValue(true)
    const findSpy = jest.spyOn(PatientProfile, 'find')

    const dosageResult = await runDosageReminderPass(new Date('2026-07-13T14:00:00.000Z'))
    const clinicalResult = await runClinicalReminderPass(new Date('2026-07-13T14:00:00.000Z'))

    expect(dosageResult).toEqual({ created: 0, skipped: 0, failed: 0 })
    expect(clinicalResult).toEqual({ created: 0, skipped: 0, failed: 0 })
    expect(findSpy).not.toHaveBeenCalled()
  })
})
