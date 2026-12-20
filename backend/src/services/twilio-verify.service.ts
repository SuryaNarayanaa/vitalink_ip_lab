import { requestLanguage } from '@alias/constants/localization'
import axios, { AxiosInstance } from 'axios'
import { config } from '@alias/config'
import logger from '@alias/utils/logger'

const TWILIO_VERIFY_BASE_URL = 'https://verify.twilio.com/v2'

export interface StartVerificationResult {
  sid?: string
  status?: string
  channel?: string
  to?: string
}

export interface CheckVerificationResult {
  sid?: string
  status?: string
  valid?: boolean
  to?: string
}

export interface TwilioVerifyClient {
  startVerification(to: string, channel?: string, language?: string): Promise<StartVerificationResult>
  checkVerification(to: string, code: string): Promise<CheckVerificationResult>
}

export function maskPhoneNumber(phoneNumber: string): string {
  const digits = phoneNumber.replace(/\D/g, '')
  if (digits.length <= 4) return '****'
  return `${'*'.repeat(Math.max(digits.length - 4, 0))}${digits.slice(-4)}`
}

function buildTwilioVerifyUrl(path: string): string {
  const encodedServiceSid = encodeURIComponent(config.twilioVerifyServiceSid)
  return `${TWILIO_VERIFY_BASE_URL}/Services/${encodedServiceSid}/${path}`
}

function sanitizeTwilioError(error: unknown): Error {
  if (axios.isAxiosError(error)) {
    const status = error.response?.status
    const code = (error.response?.data as any)?.code
    const message = status
      ? `Twilio Verify request failed with status ${status}${code ? ` and code ${code}` : ''}`
      : 'Twilio Verify request failed'
    return new Error(message)
  }

  return error instanceof Error ? new Error(error.message) : new Error('Twilio Verify request failed')
}

function getTwilioErrorDetails(error: unknown): Record<string, unknown> {
  if (!axios.isAxiosError(error)) {
    return {}
  }

  const data = error.response?.data as any
  return {
    status: error.response?.status,
    code: data?.code,
    message: data?.message,
    moreInfo: data?.more_info,
  }
}

export class TwilioVerifyService implements TwilioVerifyClient {
  private readonly httpClient: AxiosInstance

  constructor(httpClient: AxiosInstance = axios.create({ timeout: config.requestTimeoutMs })) {
    this.httpClient = httpClient
  }

  async startVerification(to: string, channel = config.twilioVerifyChannel, language?: string): Promise<StartVerificationResult> {
    try {
      const verificationParams = new URLSearchParams({
        To: to,
        Channel: channel,
        TemplateCustomSubstitutions: JSON.stringify({
          ttl: String(config.twilioVerifyTemplateTtlMinutes),
        }),
      })

      if (config.twilioVerifyTemplateSid) {
        verificationParams.set('TemplateSid', config.twilioVerifyTemplateSid)
      }

      if (language && channel === 'sms') {
        verificationParams.set('Locale', requestLanguage(language))
      }
      const send = () => this.httpClient.post(
        buildTwilioVerifyUrl('Verifications'),
        new URLSearchParams(verificationParams),
        {
          auth: {
            username: config.twilioAccountSid,
            password: config.twilioAuthToken,
          },
        }
      )

      const response = await send().catch(error => {
        // Verify returns 404 for unsupported custom-template locales or 400
        // (code 60200) for unsupported default Locale values. Never retry a
        // timeout or an ambiguous provider failure that could duplicate an SMS.
        const status = axios.isAxiosError(error) ? error.response?.status : undefined
        const code = axios.isAxiosError(error) ? (error.response?.data as any)?.code : undefined
        const unsupportedLocale = status === 404 || (status === 400 && code === 60200)
        if (!verificationParams.has('Locale') || !unsupportedLocale) throw error
        verificationParams.delete('Locale')
        return send()
      })

      logger.info('Twilio Verify verification started', {
        to: maskPhoneNumber(to),
        channel,
        provider: 'twilio_verify',
        status: response.data?.status,
      })

      return {
        sid: response.data?.sid,
        status: response.data?.status,
        channel: response.data?.channel,
        to: response.data?.to,
      }
    } catch (error) {
      logger.warn('Twilio Verify verification start failed', {
        to: maskPhoneNumber(to),
        channel,
        provider: 'twilio_verify',
        ...getTwilioErrorDetails(error),
      })
      throw sanitizeTwilioError(error)
    }
  }

  async checkVerification(to: string, code: string): Promise<CheckVerificationResult> {
    try {
      const response = await this.httpClient.post(
        buildTwilioVerifyUrl('VerificationCheck'),
        new URLSearchParams({
          To: to,
          Code: code,
        }),
        {
          auth: {
            username: config.twilioAccountSid,
            password: config.twilioAuthToken,
          },
        }
      )

      logger.info('Twilio Verify verification check completed', {
        to: maskPhoneNumber(to),
        provider: 'twilio_verify',
        status: response.data?.status,
        valid: response.data?.valid,
      })

      return {
        sid: response.data?.sid,
        status: response.data?.status,
        valid: response.data?.valid,
        to: response.data?.to,
      }
    } catch (error) {
      logger.warn('Twilio Verify verification check failed', {
        to: maskPhoneNumber(to),
        provider: 'twilio_verify',
        ...getTwilioErrorDetails(error),
      })
      throw sanitizeTwilioError(error)
    }
  }
}

export const twilioVerifyService = new TwilioVerifyService()
