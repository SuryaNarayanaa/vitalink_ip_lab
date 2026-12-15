import { describe, expect, it } from '@jest/globals'
import {
  createPatient,
  EditPatientDosageSchema,
  patientReportsQuerySchema,
  ReassignPatientSchema,
  updateProfile,
  UpdateReportSchema,
} from '@alias/validators/doctor.validator'
import { PatientProfile } from '@alias/models'

const validPatientBody = {
  name: 'Alice Patient',
  op_num: 'OP-100',
  age: 40,
  gender: 'Female' as const,
  contact_no: '9876543210',
  kin_contact_number: '9876543211',
}

describe('Doctor Portal validators and PatientProfile schema', () => {
  describe('createPatient', () => {
    it('rejects single-bound target_inr that violates default bounds', () => {
      const tooHighMin = createPatient.safeParse({
        body: { ...validPatientBody, target_inr_min: 3.5 },
      })
      expect(tooHighMin.success).toBe(false)

      const tooLowMax = createPatient.safeParse({
        body: { ...validPatientBody, target_inr_max: 1.5 },
      })
      expect(tooLowMax.success).toBe(false)
    })

    it('accepts valid single-bound target_inr and caps bounds at 20', () => {
      expect(createPatient.safeParse({
        body: { ...validPatientBody, target_inr_min: 2.5 },
      }).success).toBe(true)

      expect(createPatient.safeParse({
        body: { ...validPatientBody, target_inr_max: 21 },
      }).success).toBe(false)

      expect(createPatient.safeParse({
        body: { ...validPatientBody, target_inr_min: 20.5, target_inr_max: 25 },
      }).success).toBe(false)
    })

    it('enforces clinically safe upper bound (<= 100 mg) on daily doses', () => {
      expect(createPatient.safeParse({
        body: { ...validPatientBody, prescription: { monday: 100 } },
      }).success).toBe(true)

      expect(createPatient.safeParse({
        body: { ...validPatientBody, prescription: { monday: 101 } },
      }).success).toBe(false)
    })

    it('validates and trims kin_contact_number with accurate error message', () => {
      const nonString = createPatient.safeParse({
        body: { ...validPatientBody, kin_contact_number: 1234567890 },
      })
      expect(nonString.success).toBe(false)
      if (!nonString.success) {
        expect(nonString.error.issues[0]?.message).toContain('kin_contact_number')
      }

      expect(createPatient.safeParse({
        body: { ...validPatientBody, kin_contact_number: '  123  ' },
      }).success).toBe(false)

      expect(createPatient.safeParse({
        body: { ...validPatientBody, kin_contact_number: '1'.repeat(31) },
      }).success).toBe(false)

      const trimmed = createPatient.safeParse({
        body: { ...validPatientBody, kin_contact_number: '  +91 9876543211  ' },
      })
      expect(trimmed.success).toBe(true)
      if (trimmed.success) {
        expect(trimmed.data.body.kin_contact_number).toBe('+91 9876543211')
      }
    })
  })

  describe('EditPatientDosageSchema', () => {
    it('rejects daily doses exceeding 100 mg', () => {
      const result = EditPatientDosageSchema.safeParse({
        params: { op_num: 'OP-100' },
        body: { prescription: { monday: 150 } },
      })
      expect(result.success).toBe(false)
    })
  })

  describe('updateProfile', () => {
    it('trims name and department, enforces max length, and requires at least one field', () => {
      expect(updateProfile.safeParse({ body: {} }).success).toBe(false)
      expect(updateProfile.safeParse({ body: { name: '   ' } }).success).toBe(false)
      expect(updateProfile.safeParse({ body: { name: 'A'.repeat(201) } }).success).toBe(false)
      expect(updateProfile.safeParse({ body: { department: '   ' } }).success).toBe(false)
      expect(updateProfile.safeParse({ body: { department: 'D'.repeat(101) } }).success).toBe(false)

      const valid = updateProfile.safeParse({ body: { name: '  Dr. Alice  ', department: '  Cardiology  ' } })
      expect(valid.success).toBe(true)
      if (valid.success) {
        expect(valid.data.body.name).toBe('Dr. Alice')
        expect(valid.data.body.department).toBe('Cardiology')
      }
    })

    it('allows clearing contact_number via empty string or null', () => {
      const emptyStr = updateProfile.safeParse({ body: { contact_number: '' } })
      expect(emptyStr.success).toBe(true)
      if (emptyStr.success) expect(emptyStr.data.body.contact_number).toBe('')

      const nullVal = updateProfile.safeParse({ body: { contact_number: null } })
      expect(nullVal.success).toBe(true)
      if (nullVal.success) expect(nullVal.data.body.contact_number).toBeNull()

      expect(updateProfile.safeParse({ body: { contact_number: '12345' } }).success).toBe(false)
    })
  })

  describe('UpdateReportSchema', () => {
    it('requires at least one of is_critical, mark_reviewed, or notes', () => {
      const validParams = { op_num: 'OP-100', report_id: '507f1f77bcf86cd799439011' }
      expect(UpdateReportSchema.safeParse({ params: validParams, body: {} }).success).toBe(false)
      expect(UpdateReportSchema.safeParse({ params: validParams, body: { notes: 'Reviewed' } }).success).toBe(true)
      expect(UpdateReportSchema.safeParse({ params: validParams, body: { mark_reviewed: true } }).success).toBe(true)
      expect(UpdateReportSchema.safeParse({ params: validParams, body: { is_critical: true } }).success).toBe(true)
    })
  })

  describe('ReassignPatientSchema', () => {
    it('trims new_doctor_id and enforces min/max length', () => {
      expect(ReassignPatientSchema.safeParse({
        params: { op_num: 'OP-100' },
        body: { new_doctor_id: '   ' },
      }).success).toBe(false)

      expect(ReassignPatientSchema.safeParse({
        params: { op_num: 'OP-100' },
        body: { new_doctor_id: 'd'.repeat(101) },
      }).success).toBe(false)

      const valid = ReassignPatientSchema.safeParse({
        params: { op_num: 'OP-100' },
        body: { new_doctor_id: '  doc002  ' },
      })
      expect(valid.success).toBe(true)
      if (valid.success) expect(valid.data.body.new_doctor_id).toBe('doc002')
    })
  })

  describe('patientReportsQuerySchema', () => {
    it('validates include_urls strictly', () => {
      expect(patientReportsQuerySchema.safeParse({ params: { op_num: 'OP-100' }, query: {} }).success).toBe(true)
      expect(patientReportsQuerySchema.safeParse({ params: { op_num: 'OP-100' }, query: { include_urls: 'true' } }).success).toBe(true)
      expect(patientReportsQuerySchema.safeParse({ params: { op_num: 'OP-100' }, query: { include_urls: 'false' } }).success).toBe(true)
      expect(patientReportsQuerySchema.safeParse({ params: { op_num: 'OP-100' }, query: { include_urls: 'yes' } }).success).toBe(false)
      expect(patientReportsQuerySchema.safeParse({ params: { op_num: 'OP-100' }, query: { extra: '1' } }).success).toBe(false)
    })
  })

  describe('PatientProfile Mongoose schema', () => {
    it('rejects inverted target_inr bounds and doses > 100 mg', () => {
      const inverted = new PatientProfile({
        demographics: { name: 'Bad Target' },
        medical_config: { target_inr: { min: 3.5, max: 2.5 } },
      })
      expect(inverted.validateSync()).toBeDefined()

      const excessiveDose = new PatientProfile({
        demographics: { name: 'High Dose' },
        weekly_dosage: { monday: 120 },
      })
      expect(excessiveDose.validateSync()).toBeDefined()

      const longKin = new PatientProfile({
        demographics: {
          name: 'Long Kin',
          next_of_kin: { name: 'N'.repeat(201), relation: 'R'.repeat(101), phone: '9'.repeat(31) },
        },
      })
      expect(longKin.validateSync()).toBeDefined()
    })
  })
})
