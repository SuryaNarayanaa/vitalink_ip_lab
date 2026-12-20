import { afterEach, describe, expect, it, jest } from '@jest/globals'
import mongoose from 'mongoose'
import { updateReport } from '@alias/controllers/doctor.controller'
import { getProfile } from '@alias/controllers/patient.controller'
import User from '@alias/models/user.model'
import AuditLog from '@alias/models/auditlog.model'
import PatientProfile from '@alias/models/patientprofile.model'
import Hospital from '@alias/models/hospital.model'
import * as doctorUpdateNotif from '@alias/services/doctor-update-notification.service'
import * as presentationCopy from '@alias/services/presentation-copy.service'
import * as auditScope from '@alias/services/audit-scope.service'
import { UserType } from '@alias/validators'

function runHandler(handler: any, req: any) {
  const headers: Record<string, string> = {}
  return new Promise<{ statusCode: number; body: any; headers: Record<string, string> }>((resolve, reject) => {
    const res: any = {
      statusCode: 0,
      body: null,
      set: jest.fn((k: string, v: string) => {
        headers[k] = v
        return res
      }),
      setHeader: jest.fn((k: string, v: string) => {
        headers[k] = v
        return res
      }),
      status: jest.fn((code: number) => {
        res.statusCode = code
        return res
      }),
      json: jest.fn((payload: any) => {
        res.body = payload
        resolve({ statusCode: res.statusCode, body: payload, headers })
        return res
      }),
    }
    const next = (err?: unknown) => {
      if (err) reject(err)
      else resolve({ statusCode: res.statusCode, body: res.body, headers })
    }
    Promise.resolve(handler(req, res, next)).catch(reject)
  })
}

describe('Doctor report review confirmation & Patient home today_dose (unit)', () => {
  afterEach(() => {
    jest.restoreAllMocks()
  })

  it('updateReport skips DB write and patient notification when notes are unchanged without mark_reviewed', async () => {
    const doctorId = new mongoose.Types.ObjectId()
    const doctorProfileId = new mongoose.Types.ObjectId()
    const patientUserId = new mongoose.Types.ObjectId()
    const patientProfileId = new mongoose.Types.ObjectId()
    const hospitalId = new mongoose.Types.ObjectId()
    const reportId = new mongoose.Types.ObjectId()

    const existingReport = {
      _id: reportId,
      inr_value: 2.6,
      notes: 'Keep current dose',
      is_critical: false,
      review_status: 'pending',
    }
    const patientProfileDoc: any = {
      _id: patientProfileId,
      hospital_id: hospitalId,
      assigned_doctor_id: doctorId,
      account_status: 'Active',
      inr_history: { id: (id: string) => (String(id) === String(reportId) ? existingReport : null) },
    }

    jest.spyOn(User, 'find').mockReturnValue({
      limit: async () => [{ _id: patientUserId, profile_id: patientProfileId, user_type: UserType.PATIENT, preferred_locale: 'en' }],
    } as any)
    jest.spyOn(PatientProfile, 'findById').mockResolvedValue(patientProfileDoc)
    jest.spyOn(Hospital, 'findById').mockReturnValue({ select: () => ({ lean: async () => ({ _id: hospitalId }) }) } as any)
    const updateSpy = jest.spyOn(PatientProfile, 'findOneAndUpdate')
    const notifySpy = jest.spyOn(doctorUpdateNotif, 'createDoctorUpdateNotification').mockResolvedValue(null as any)
    const auditSpy = jest.spyOn(AuditLog, 'create').mockResolvedValue({} as any)
    jest.spyOn(auditScope, 'snapshotUserAuditScope').mockResolvedValue({
      actor_hospital_id: hospitalId,
      actor_login_id: 'DOC01',
    } as any)

    const req: any = {
      params: { op_num: 'OP-1001', report_id: String(reportId) },
      body: { notes: 'Keep current dose' },
      user: { user_id: String(doctorId), user_type: UserType.DOCTOR },
      authUser: {
        _id: doctorId,
        user_type: UserType.DOCTOR,
        profile_id: doctorProfileId,
        hospital_id: String(hospitalId),
        is_active: true,
      },
      ip: '127.0.0.1',
      headers: { 'user-agent': 'jest' },
      get: () => 'jest',
    }
    const res = await runHandler(updateReport, req)

    expect(res.statusCode).toBe(200)
    expect(updateSpy).not.toHaveBeenCalled()
    expect(notifySpy).not.toHaveBeenCalled()
    expect(auditSpy).not.toHaveBeenCalled()
  })

  it('updateReport emits accurate notes_updated vs reviewed notification metadata and copy', async () => {
    const doctorId = new mongoose.Types.ObjectId()
    const doctorProfileId = new mongoose.Types.ObjectId()
    const patientUserId = new mongoose.Types.ObjectId()
    const patientProfileId = new mongoose.Types.ObjectId()
    const hospitalId = new mongoose.Types.ObjectId()
    const reportId = new mongoose.Types.ObjectId()

    const copyMap: Record<string, string> = {
      'notification.reportUpdated.title': 'Doctor note added',
      'notification.reportUpdated.message': 'Your doctor added notes to your INR report.',
      'notification.reportReviewed.title': 'Report reviewed',
      'notification.reportReviewed.message': 'Your doctor reviewed your INR report.',
    }
    jest.spyOn(presentationCopy, 'getServerCopy').mockResolvedValue(((key: string) => copyMap[key] ?? key) as any)
    jest.spyOn(User, 'find').mockReturnValue({
      limit: async () => [{ _id: patientUserId, profile_id: patientProfileId, user_type: UserType.PATIENT, preferred_locale: 'en' }],
    } as any)
    const notifySpy = jest.spyOn(doctorUpdateNotif, 'createDoctorUpdateNotification').mockResolvedValue(null as any)
    jest.spyOn(AuditLog, 'create').mockResolvedValue({} as any)
    jest.spyOn(auditScope, 'snapshotUserAuditScope').mockResolvedValue({
      actor_hospital_id: hospitalId,
      actor_login_id: 'DOC01',
    } as any)

    // 1. Notes-only save on a pending report
    const pendingReport = {
      _id: reportId,
      inr_value: 2.6,
      notes: '',
      is_critical: false,
      review_status: 'pending',
    }
    jest.spyOn(PatientProfile, 'findById').mockResolvedValue({
      _id: patientProfileId,
      hospital_id: hospitalId,
      assigned_doctor_id: doctorId,
      account_status: 'Active',
      inr_history: { id: () => pendingReport },
    } as any)
    jest.spyOn(PatientProfile, 'findOneAndUpdate').mockResolvedValue({
      inr_history: { id: () => ({ ...pendingReport, notes: 'Recheck in 1 week' }) },
    } as any)

    const baseReq: any = {
      params: { op_num: 'OP-1001', report_id: String(reportId) },
      user: { user_id: String(doctorId), user_type: UserType.DOCTOR },
      authUser: {
        _id: doctorId,
        user_type: UserType.DOCTOR,
        profile_id: doctorProfileId,
        hospital_id: String(hospitalId),
        is_active: true,
      },
      ip: '127.0.0.1',
      headers: { 'user-agent': 'jest' },
      get: () => 'jest',
    }

    const resNotes = await runHandler(updateReport, { ...baseReq, body: { notes: 'Recheck in 1 week' } })
    expect(resNotes.statusCode).toBe(200)
    expect(notifySpy).toHaveBeenCalledWith(expect.objectContaining({
      changeType: 'REPORT_UPDATED',
      title: 'Doctor note added',
      message: 'Your doctor added notes to your INR report.',
      templateKeyOverride: 'reportUpdated',
      extraData: { report_id: String(reportId), review_outcome: 'notes_updated' },
      changedFields: ['inr_history.notes'],
    }))

    // 2. Explicit mark_reviewed save
    notifySpy.mockClear()
    jest.spyOn(PatientProfile, 'findOneAndUpdate').mockResolvedValue({
      inr_history: { id: () => ({ ...pendingReport, review_status: 'reviewed' }) },
    } as any)

    const resReviewed = await runHandler(updateReport, { ...baseReq, body: { mark_reviewed: true } })
    expect(resReviewed.statusCode).toBe(200)
    expect(notifySpy).toHaveBeenCalledWith(expect.objectContaining({
      changeType: 'REPORT_UPDATED',
      title: 'Report reviewed',
      message: 'Your doctor reviewed your INR report.',
      templateKeyOverride: 'reportReviewed',
      extraData: { report_id: String(reportId), review_outcome: 'reviewed' },
      changedFields: ['inr_history.review_status'],
    }))
  })

  it('getProfile?view=home computes today_dose without exposing taken_doses or doctor_updates', async () => {
    const userId = new mongoose.Types.ObjectId()
    const profileId = new mongoose.Types.ObjectId()
    const hospitalId = new mongoose.Types.ObjectId()
    const doctorUserId = new mongoose.Types.ObjectId()
    const doctorProfileId = new mongoose.Types.ObjectId()

    const aggregateRow = {
      _id: profileId,
      hospital_id: hospitalId,
      assigned_doctor_id: doctorUserId,
      demographics: { name: 'Asha Rao', age: 42, gender: 'Female' },
      weekly_dosage: {
        monday: 2.5, tuesday: 2.5, wednesday: 2.5,
        thursday: 2.5, friday: 2.5, saturday: 2.5, sunday: 2.5,
      },
      health_logs: [],
      medical_config: {
        therapy_drug: 'Warfarin',
        therapy_start_date: new Date('2025-01-01T00:00:00.000Z'),
        target_inr: { min: 2.0, max: 3.0 },
        instructions: ['Take after dinner'],
      },
      inr_history: [
        {
          _id: new mongoose.Types.ObjectId(),
          test_date: new Date('2026-12-19T00:00:00.000Z'),
          inr_value: 2.4,
          review_status: 'pending',
        },
      ],
      _today_taken: [],
      account: { _id: userId, login_id: 'OP-1001', user_type: UserType.PATIENT, user_type_model: 'PatientProfile' },
      doctor: [{ _id: doctorUserId, profile_id: doctorProfileId, user_type_model: 'DoctorProfile' }],
      doctorProfile: [{ _id: doctorProfileId, name: 'Dr. Meera', hospital_id: hospitalId }],
    }

    jest.spyOn(PatientProfile, 'aggregate').mockResolvedValue([aggregateRow] as any)

    const req: any = {
      query: { view: 'home' },
      user: { user_id: String(userId), user_type: UserType.PATIENT },
      authUser: {
        _id: userId,
        user_type: UserType.PATIENT,
        profile_id: profileId,
        hospital_id: String(hospitalId),
        is_active: true,
      },
    }
    const res = await runHandler(getProfile, req)

    expect(res.statusCode).toBe(200)
    expect(res.body.data.doctor_updates).toBeUndefined()
    expect(res.body.data.patient.profile_id.medical_config.taken_doses).toBeUndefined()
    expect(res.body.data.patient.profile_id.inr_history[0].review_status).toBe('pending')
    expect(res.body.data.today_dose).toMatchObject({
      amount: 2.5,
      state: 'pending',
    })
    expect(typeof res.body.data.today_dose.date).toBe('string')
    expect(typeof res.body.data.today_dose.timezone).toBe('string')
  })
})
