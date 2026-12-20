import { languages, requestLanguage, symptoms } from '@alias/constants/localization'
import { NotificationType } from '@alias/models/notification.model'
import { buildSafePushPayload } from '@alias/services/notification-delivery.service'
import {
  formatLocalizedTemplate,
  getServerCopy,
  translateTemplate,
} from '@alias/services/presentation-copy.service'
import { TwilioVerifyService } from '@alias/services/twilio-verify.service'
import { updateHealthLogSchema } from '@alias/validators/patient.validator'
import { setLanguageController } from '@alias/controllers/auth.controller'
import { User } from '@alias/models'
import { UserType } from '@alias/validators'
import { AxiosError } from 'axios'

describe('Backend localization support', () => {
  test('requestLanguage resolves supported BCP-47 tags with fallback to preferred or en', () => {
    expect(languages).toEqual(expect.arrayContaining(['en', 'ta', 'kn', 'ml', 'te', 'hi']))
    expect(requestLanguage('ta-IN,ta;q=0.9,en;q=0.8')).toBe('ta')
    expect(requestLanguage('HI')).toBe('hi')
    expect(requestLanguage('fr-FR', 'ml')).toBe('ml')
    expect(requestLanguage(undefined, 'kn')).toBe('kn')
    expect(requestLanguage('en', 'ta')).toBe('en')
    expect(requestLanguage(undefined, 'unsupported')).toBe('en')
  })

  test('translateTemplate and formatLocalizedTemplate localize server copy and preserve placeholders', async () => {
    for (const locale of ['ta', 'kn', 'ml', 'te', 'hi']) {
      const copy = await getServerCopy(locale)
      const dosageTitle = copy('notification.dosage.title')
      expect(dosageTitle).toBeTruthy()
      expect(dosageTitle).not.toBe('Time for your medication')

      const dosageMsg = copy('notification.dosage.message', { drugName: 'Warfarin', dose: 5 })
      expect(dosageMsg).toContain('Warfarin')
      expect(dosageMsg).toContain('5')
      expect(dosageMsg).not.toContain('{drugName}')
      expect(dosageMsg).not.toContain('{dose}')

      const reportMsg = formatLocalizedTemplate(
        locale,
        '{patient} submitted an INR of {value}. Open Reports to review against their prescribed target.',
        { patient: 'Asha', value: 2.8 },
      )
      expect(reportMsg).toContain('Asha')
      expect(reportMsg).toContain('2.8')
      expect(reportMsg).not.toContain('{patient}')
    }

    // Single-pass substitution prevents user input containing braces from expanding.
    expect(
      formatLocalizedTemplate(
        'en',
        '{patient} submitted an INR of {value}. Open Reports to review against their prescribed target.',
        { patient: '{value}', value: 3.1 },
      ),
    ).toContain('{value} submitted an INR of 3.1.')

    expect(translateTemplate('ta', 'unknown.key', 'Fallback')).toBe('Fallback')
  })

  test('buildSafePushPayload localizes patient and doctor push copy while keeping admins in English', () => {
    const copy = (key: string) => key

    for (const locale of ['ta', 'kn', 'ml', 'te', 'hi']) {
      const patientPayload = buildSafePushPayload({
        notificationId: 'n-1',
        type: NotificationType.DOSAGE_REMINDER,
        recipientUserType: 'PATIENT',
        language: locale,
        copy,
      })
      expect(patientPayload.title).not.toBe('Dosage Reminder')
      expect(patientPayload.body).not.toBe('Time to take and log your scheduled dose.')
      expect(patientPayload.data).toEqual({ notification_id: 'n-1' })

      const doctorPayload = buildSafePushPayload({
        notificationId: 'n-2',
        type: NotificationType.REPORT_AVAILABLE,
        recipientUserType: 'DOCTOR',
        language: locale,
        copy,
      })
      expect(doctorPayload.title).not.toBe('New INR Report')
      expect(doctorPayload.body).not.toBe('A patient uploaded their INR report.')
    }

    const adminPayload = buildSafePushPayload({
      notificationId: 'n-3',
      type: NotificationType.SYSTEM_ANNOUNCEMENT,
      recipientUserType: 'ADMIN',
      language: 'ta',
      copy,
    })
    expect(adminPayload).toEqual({
      title: 'VitaLink Announcement',
      body: 'A new system announcement is available.',
      data: { notification_id: 'n-3' },
    })
  })

  test('TwilioVerifyService passes Locale for SMS and retries once without Locale only on unsupported-locale errors', async () => {
    const post = jest.fn().mockResolvedValue({
      data: { sid: 'v1', status: 'pending', channel: 'sms', to: '+919999999999' },
    })
    const service = new TwilioVerifyService({ post } as any)
    await service.startVerification('+919999999999', 'sms', 'ta')

    expect(post).toHaveBeenCalledTimes(1)
    expect(new URLSearchParams(post.mock.calls[0][1].toString()).get('Locale')).toBe('ta')

    // 404 unsupported template locale falls back by omitting Locale.
    const err404 = new AxiosError('Not Found', 'ERR_BAD_REQUEST', undefined, undefined, {
      status: 404,
      statusText: 'Not Found',
      headers: {},
      config: {} as any,
      data: { code: 20404 },
    })
    const post404 = jest
      .fn()
      .mockRejectedValueOnce(err404)
      .mockResolvedValueOnce({ data: { sid: 'v2', status: 'pending', channel: 'sms' } })
    const fallbackService = new TwilioVerifyService({ post: post404 } as any)
    await fallbackService.startVerification('+919999999999', 'sms', 'ml')
    expect(post404).toHaveBeenCalledTimes(2)
    expect(new URLSearchParams(post404.mock.calls[0][1].toString()).get('Locale')).toBe('ml')
    expect(new URLSearchParams(post404.mock.calls[1][1].toString()).has('Locale')).toBe(false)

    // 400 code 60200 invalid default Locale also falls back once.
    const err60200 = new AxiosError('Bad Request', 'ERR_BAD_REQUEST', undefined, undefined, {
      status: 400,
      statusText: 'Bad Request',
      headers: {},
      config: {} as any,
      data: { code: 60200 },
    })
    const post60200 = jest
      .fn()
      .mockRejectedValueOnce(err60200)
      .mockResolvedValueOnce({ data: { sid: 'v3', status: 'pending', channel: 'sms' } })
    await new TwilioVerifyService({ post: post60200 } as any).startVerification('+919999999999', 'sms', 'kn')
    expect(post60200).toHaveBeenCalledTimes(2)

    // 500 server error must NOT retry to avoid duplicate SMS sends.
    const err500 = new AxiosError('Server Error', 'ERR_BAD_RESPONSE', undefined, undefined, {
      status: 500,
      statusText: 'Internal Server Error',
      headers: {},
      config: {} as any,
      data: {},
    })
    const post500 = jest.fn().mockRejectedValueOnce(err500)
    await expect(
      new TwilioVerifyService({ post: post500 } as any).startVerification('+919999999999', 'sms', 'ta'),
    ).rejects.toThrow(/status 500/)
    expect(post500).toHaveBeenCalledTimes(1)
  })

  test('updateHealthLogSchema validates structured symptom_codes against canonical side-effect prefixes', () => {
    const validOnlyCodes = updateHealthLogSchema.safeParse({
      body: {
        type: 'SIDE_EFFECT',
        symptom_codes: ['BLACK_OR_BLOODY_STOOL', 'SEVERE_HEADACHE'],
        description: `${symptoms.BLACK_OR_BLOODY_STOOL}, ${symptoms.SEVERE_HEADACHE}`,
      },
    })
    expect(validOnlyCodes.success).toBe(true)

    const validWithDetails = updateHealthLogSchema.safeParse({
      body: {
        type: 'SIDE_EFFECT',
        symptom_codes: ['VISION_CHANGES'],
        description: `${symptoms.VISION_CHANGES}\n\nAdditional details: Blurred vision in evening`,
      },
    })
    expect(validWithDetails.success).toBe(true)

    const mismatched = updateHealthLogSchema.safeParse({
      body: {
        type: 'SIDE_EFFECT',
        symptom_codes: ['VISION_CHANGES'],
        description: 'Something else',
      },
    })
    expect(mismatched.success).toBe(false)

    const wrongType = updateHealthLogSchema.safeParse({
      body: {
        type: 'ILLNESS',
        symptom_codes: ['VISION_CHANGES'],
        description: symptoms.VISION_CHANGES,
      },
    })
    expect(wrongType.success).toBe(false)
  })

  test('setLanguageController enforces role, strict payload, and persists preferred_locale', async () => {
    const run = (req: any) =>
      new Promise<{ status?: number; body?: any; error?: any }>((resolve) => {
        const res: any = {
          status(code: number) {
            this._status = code
            return this
          },
          json(payload: any) {
            resolve({ status: this._status, body: payload })
          },
        }
        setLanguageController(req, res, (err?: any) => resolve({ error: err }))
      })

    // Rejects admins with 403.
    const adminRes = await run({
      user: { user_id: 'u1', user_type: UserType.ADMIN },
      body: { preferred_locale: 'ta' },
    })
    expect(adminRes.error?.statusCode).toBe(403)

    // Rejects null/array/unknown/extra-field bodies with 400.
    for (const badBody of [null, undefined, ['ta'], { preferred_locale: 'fr' }, { preferred_locale: 'ta', extra: true }]) {
      const badRes = await run({
        user: { user_id: 'u2', user_type: UserType.PATIENT },
        body: badBody,
      })
      expect(badRes.error?.statusCode).toBe(400)
    }

    // Updates patient preference with 200.
    const updateSpy = jest
      .spyOn(User, 'updateOne')
      .mockResolvedValue({ matchedCount: 1 } as any)
    try {
      const okRes = await run({
        user: { user_id: 'u2', user_type: UserType.PATIENT },
        body: { preferred_locale: 'ta' },
      })
      expect(okRes.status).toBe(200)
      expect(okRes.body?.data).toEqual({ preferred_locale: 'ta' })
      expect(updateSpy).toHaveBeenCalledWith(
        { _id: 'u2', user_type: UserType.PATIENT, is_active: true },
        { $set: { preferred_locale: 'ta' } },
        { runValidators: true },
      )
    } finally {
      updateSpy.mockRestore()
    }
  })
})
