import { EventEmitter } from 'events'
import jwt from 'jsonwebtoken'
import { StatusCodes } from 'http-status-codes'
import { config } from '@alias/config'
import { UserType } from '@alias/validators'
import { FileAsset, Notification, User } from '@alias/models'
import DeviceToken from '@alias/models/DeviceToken.model'
import { FileAssetPurpose, FileAssetStatus } from '@alias/models/fileasset.model'
import { AllowDoctor, AllowPatient } from '@alias/middlewares'
import {
  deactivateAllDeviceTokensForUser,
  deactivateDeviceTokensForSession,
  registerDeviceToken,
} from '@alias/services/device-token.service'
import { deregisterDeviceByToken } from '@alias/controllers/device.controller'
import { changePasswordSchema } from '@alias/validators/user.validator'
import {
  getUserNotifications,
  markNotificationRead,
} from '@alias/services/notification.service'
import {
  __resetReconcileCooldownForTests,
  reconcileMissingPushOutboxes,
} from '@alias/services/notification-delivery.service'
import {
  resolveAssetDownloadUrl,
  resolveAssetDownloadUrls,
} from '@alias/services/fileasset.service'
import {
  MAX_STREAMS_PER_IP,
  closeUserStreams,
  hasOpenNotificationStream,
  registerUserNotificationStream,
} from '@alias/services/realtime-notification.service'
import { verifyNotificationStreamTicket } from '@alias/services/notification-stream-ticket.service'
import { resolveStreamUserOrThrow } from '@alias/services/notification-stream-auth.service'
import {
  changePasswordController,
  logoutController,
  verifyLoginOtpController,
} from '@alias/controllers/auth.controller'
import { AuditLog, DoctorProfile, OtpChallenge } from '@alias/models'
import { OtpChallengePurpose, OtpChallengeStatus } from '@alias/models/otpchallenge.model'
import * as otpService from '@alias/services/otp.service'
import * as loginLockout from '@alias/services/login-lockout.service'
import * as hospitalAccess from '@alias/services/hospital-access.service'
import * as authSessionService from '@alias/services/auth-session.service'
import * as auditScope from '@alias/services/audit-scope.service'
import * as utils from '@alias/utils'
import * as authProvider from '@alias/middlewares/authProvider.middleware'
import * as configService from '@alias/services/config.service'

function createMockSseResponse(req?: any) {
  const emitter = new EventEmitter()
  const chunks: string[] = []
  const res: any = Object.assign(emitter, {
    req,
    writableEnded: false,
    destroyed: false,
    headers: {} as Record<string, string>,
    setTimeout: jest.fn(),
    setHeader: jest.fn((k: string, v: string) => { res.headers[k] = v }),
    flushHeaders: jest.fn(),
    write: jest.fn((chunk: string) => {
      chunks.push(chunk)
      return true
    }),
    end: jest.fn(() => {
      res.writableEnded = true
      emitter.emit('close')
    }),
    chunks,
  })
  return res
}

describe('Workstream A hardening', () => {
  afterEach(() => {
    jest.restoreAllMocks()
    jest.useRealTimers()
  })

  describe('1. SSE stream eviction, timeouts, expiry, and IP cap', () => {
    test('defaults MAX_STREAMS_PER_IP to 50 for clinic NATs', () => {
      expect(config.maxStreamsPerIp).toBe(50)
      expect(MAX_STREAMS_PER_IP).toBe(50)
    })

    test('disables req/res timeouts, tracks sessionId, and closes matching streams on closeUserStreams', async () => {
      const req1 = { setTimeout: jest.fn() } as any
      const res1 = createMockSseResponse(req1)
      const res2 = createMockSseResponse()

      const r1 = registerUserNotificationStream('sse-user-1', res1, {
        ip: '10.0.0.1',
        req: req1,
        sessionId: 'sess-a',
      })
      const r2 = registerUserNotificationStream('sse-user-1', res2, {
        ip: '10.0.0.1',
        sessionId: 'sess-b',
      })
      expect(r1.ok).toBe(true)
      expect(r2.ok).toBe(true)
      expect(req1.setTimeout).toHaveBeenCalledWith(0)
      expect(res1.setTimeout).toHaveBeenCalledWith(0)
      expect(hasOpenNotificationStream('sse-user-1')).toBe(true)

      // Closing only sess-a leaves sess-b open
      closeUserStreams('sse-user-1', 'sess-a')
      expect(res1.end).toHaveBeenCalledTimes(1)
      expect(res2.end).not.toHaveBeenCalled()
      expect(hasOpenNotificationStream('sse-user-1')).toBe(true)

      // Closing all streams for user closes sess-b
      closeUserStreams('sse-user-1')
      expect(res2.end).toHaveBeenCalledTimes(1)
      expect(hasOpenNotificationStream('sse-user-1')).toBe(false)
    })

    test('closes expired streams during heartbeat', () => {
      jest.useFakeTimers()
      const res = createMockSseResponse()
      const result = registerUserNotificationStream('sse-user-exp', res, {
        ip: '10.0.0.2',
        expiresAt: new Date(Date.now() + 10_000),
      })
      expect(result.ok).toBe(true)

      jest.advanceTimersByTime(25_000)
      expect(res.end).toHaveBeenCalledTimes(1)
      expect(hasOpenNotificationStream('sse-user-exp')).toBe(false)
    })
  })

  describe('2. SSE ticket & stream auth hardening', () => {
    test('verifyNotificationStreamTicket pins HS256 and accepts valid HS256 ticket', () => {
      const token = jwt.sign(
        {
          user_id: '507f1f77bcf86cd799439011',
          user_type: UserType.PATIENT,
          purpose: 'notification_stream',
          jti: 'jti-1',
          session_id: 'sess-1',
          token_id: 'tok-1',
          security_version: 0,
        },
        config.jwtSecret,
        { algorithm: 'HS256', expiresIn: 30 },
      )
      const parsed = verifyNotificationStreamTicket(token, UserType.PATIENT)
      expect(parsed?.jti).toBe('jti-1')

      // Token signed with HS512 must be rejected
      const hs512 = jwt.sign(
        {
          user_id: '507f1f77bcf86cd799439011',
          user_type: UserType.PATIENT,
          purpose: 'notification_stream',
          jti: 'jti-2',
          session_id: 'sess-1',
          token_id: 'tok-1',
          security_version: 0,
        },
        config.jwtSecret,
        { algorithm: 'HS512', expiresIn: 30 },
      )
      expect(verifyNotificationStreamTicket(hs512, UserType.PATIENT)).toBeNull()
    })

    test('resolveStreamUserOrThrow enforces hasHospitalAccess on Bearer token path', async () => {
      jest.spyOn(authProvider, 'validateAuthToken').mockResolvedValueOnce({
        hospitalId: 'h1',
        payload: { user_id: 'u1', user_type: UserType.PATIENT, session_id: 's1' } as any,
        user: { _id: 'u1', is_active: true, user_type: UserType.PATIENT, security_version: 1 } as any,
      })
      const req: any = { headers: { authorization: 'Bearer test-token' }, query: {} }
      const hasHospitalAccess = jest.fn(async () => false)

      await expect(
        resolveStreamUserOrThrow(req, UserType.PATIENT, hasHospitalAccess),
      ).rejects.toMatchObject({ statusCode: StatusCodes.FORBIDDEN })
      expect(hasHospitalAccess).toHaveBeenCalledTimes(1)
    })

    test('consumeStreamTicketJti does not call client.get when getdel returns null', async () => {
      jest.resetModules()
      const mockClient = {
        getdel: jest.fn(async () => null),
        get: jest.fn(async () => '1'),
        del: jest.fn(async () => 1),
        set: jest.fn(async () => { throw new Error('redis down') }),
      }
      jest.doMock('@alias/config/redis', () => ({
        isRedisConfigured: () => true,
        getRedisClient: () => mockClient,
        ensureRedisConnected: async () => true,
      }))
      const ticketSvc = await import('@alias/services/notification-stream-ticket.service')

      const consumed = await ticketSvc.consumeStreamTicketJti('missing-jti')
      expect(consumed).toBe(false)
      expect(mockClient.getdel).toHaveBeenCalledWith('stream-ticket:missing-jti')
      expect(mockClient.get).not.toHaveBeenCalled()

      // Issuing falls back to localUnusedTickets when Redis set throws
      const ticket = await ticketSvc.createNotificationStreamTicket({
        userId: '507f1f77bcf86cd799439011',
        userType: UserType.DOCTOR,
        sessionId: 'sess-1',
        tokenId: 'tok-1',
        securityVersion: 0,
      })
      expect(typeof ticket).toBe('string')
      jest.dontMock('@alias/config/redis')
    })
  })

  describe('3. changePasswordSchema strictness & max length', () => {
    test('rejects unknown fields and passwords longer than 1024 chars', () => {
      const unknownField = changePasswordSchema.safeParse({
        body: {
          current_password: 'OldPassword1!',
          new_password: 'NewPassword1!',
          extra: 'nope',
        },
      })
      expect(unknownField.success).toBe(false)

      const tooLong = changePasswordSchema.safeParse({
        body: {
          current_password: 'A'.repeat(1025),
          new_password: 'NewPassword1!',
        },
      })
      expect(tooLong.success).toBe(false)
    })

    test('changePasswordController rejects locked accounts and records failed attempts on wrong current_password', async () => {
      jest.spyOn(auditScope, 'snapshotUserAuditScope').mockResolvedValue({} as any)
      jest.spyOn(AuditLog, 'create').mockResolvedValue({} as any)
      const recordSpy = jest.spyOn(loginLockout, 'recordFailedLoginAttempt').mockResolvedValue({
        failedAttempts: 1,
        accountLocked: false,
      } as any)

      // 1) Locked account is rejected with 423
      jest.spyOn(User, 'findById').mockReturnValueOnce({
        select: async () => ({
          _id: '507f1f77bcf86cd799439011',
          user_type: UserType.DOCTOR,
          is_active: true,
          locked_until: new Date(Date.now() + 60_000),
          salt: 'salt',
          password: 'hash',
        }),
      } as any)
      const nextLocked = jest.fn()
      changePasswordController(
        {
          user: { user_id: '507f1f77bcf86cd799439011', user_type: UserType.DOCTOR },
          body: { current_password: 'OldPassword1!', new_password: 'NewPassword1!' },
          headers: {},
          socket: {},
        } as any,
        {} as any,
        nextLocked,
      )
      await new Promise((resolve) => setImmediate(resolve))
      expect(nextLocked).toHaveBeenCalledWith(expect.objectContaining({ statusCode: StatusCodes.LOCKED }))

      // 2) Wrong current_password records failed login attempt
      jest.spyOn(User, 'findById').mockReturnValueOnce({
        select: async () => ({
          _id: '507f1f77bcf86cd799439011',
          user_type: UserType.DOCTOR,
          is_active: true,
          salt: 'salt',
          password: 'hash',
        }),
      } as any)
      jest.spyOn(utils, 'comparePasswords').mockResolvedValueOnce(false)
      const nextWrong = jest.fn()
      changePasswordController(
        {
          user: { user_id: '507f1f77bcf86cd799439011', user_type: UserType.DOCTOR },
          body: { current_password: 'WrongPassword1!', new_password: 'NewPassword1!' },
          headers: {},
          socket: {},
        } as any,
        {} as any,
        nextWrong,
      )
      await new Promise((resolve) => setImmediate(resolve))
      expect(recordSpy).toHaveBeenCalledWith('507f1f77bcf86cd799439011')
      expect(nextWrong).toHaveBeenCalledWith(expect.objectContaining({ statusCode: StatusCodes.UNAUTHORIZED }))
    })
  })

  describe('4. Login OTP verify/resend hardening & logout stream/token cleanup', () => {
    test('verifyLoginOtpController counts final LOCKED attempt when attemptConsumed is true, and rejects locked/inactive-hospital users', async () => {
      const challengeId = '507f1f77bcf86cd799439020'
      const userId = '507f1f77bcf86cd799439021'
      const profileId = '507f1f77bcf86cd799439022'
      const phone = '+919876543210'

      jest.spyOn(OtpChallenge, 'findById').mockResolvedValue({
        _id: challengeId,
        user_id: userId,
        user_type: UserType.DOCTOR,
        purpose: OtpChallengePurpose.PHONE_FIRST_LOGIN,
        security_version: 0,
        profile_id: profileId,
        phone_hash: otpService.hashPhoneNumber(phone),
        status: OtpChallengeStatus.PENDING,
      } as any)

      // Locked user rejected before OTP check
      jest.spyOn(User, 'findOne').mockResolvedValueOnce({
        _id: userId,
        user_type: UserType.DOCTOR,
        is_active: true,
        security_version: 0,
        profile_id: profileId,
        locked_until: new Date(Date.now() + 60_000),
      } as any)
      const nextLocked = jest.fn()
      verifyLoginOtpController(
        { body: { challenge_id: challengeId, code: '123456' }, headers: {}, socket: {} } as any,
        {} as any,
        nextLocked,
      )
      await new Promise((resolve) => setImmediate(resolve))
      expect(nextLocked).toHaveBeenCalledWith(expect.objectContaining({ statusCode: StatusCodes.LOCKED }))

      // Final wrong code transitioning PENDING -> LOCKED (attemptConsumed: true) records failure
      jest.spyOn(User, 'findOne').mockResolvedValueOnce({
        _id: userId,
        user_type: UserType.DOCTOR,
        is_active: true,
        security_version: 0,
        profile_id: profileId,
      } as any)
      jest.spyOn(hospitalAccess, 'hasActiveHospitalAccess').mockResolvedValueOnce(true)
      jest.spyOn(DoctorProfile, 'findById').mockReturnValueOnce({
        select: async () => ({
          contact_number: '9876543210',
          phone_verification: { status: 'UNVERIFIED' },
        }),
      } as any)
      jest.spyOn(otpService, 'verifyOtpChallenge').mockResolvedValueOnce({
        verified: false,
        result: otpService.OtpVerificationResult.LOCKED,
        attemptConsumed: true,
        update: { attempt_count: 5, status: OtpChallengeStatus.LOCKED },
      } as any)
      const recordSpy = jest.spyOn(loginLockout, 'recordFailedLoginAttempt').mockResolvedValue({
        failedAttempts: 5,
        accountLocked: true,
      } as any)

      const nextFinal = jest.fn()
      verifyLoginOtpController(
        { body: { challenge_id: challengeId, code: '000000' }, headers: {}, socket: {} } as any,
        {} as any,
        nextFinal,
      )
      await new Promise((resolve) => setImmediate(resolve))
      expect(recordSpy).toHaveBeenCalledWith(userId)
      expect(nextFinal).toHaveBeenCalledWith(expect.objectContaining({ statusCode: StatusCodes.LOCKED }))
    })

    test('logoutController closes session SSE streams and deactivates session device tokens', async () => {
      const resStream = createMockSseResponse()
      registerUserNotificationStream('logout-user-1', resStream, {
        ip: '10.0.0.9',
        sessionId: 'logout-sess-1',
      })
      expect(hasOpenNotificationStream('logout-user-1')).toBe(true)

      jest.spyOn(authSessionService, 'revokeAuthSessionById').mockResolvedValueOnce(null as any)
      jest.spyOn(auditScope, 'snapshotUserAuditScope').mockResolvedValueOnce({} as any)
      jest.spyOn(AuditLog, 'create').mockResolvedValueOnce({} as any)
      const tokenSpy = jest.spyOn(DeviceToken, 'updateMany').mockResolvedValueOnce({ modifiedCount: 1 } as any)

      const res: any = { status: jest.fn().mockReturnThis(), json: jest.fn() }
      const next = jest.fn()
      logoutController(
        {
          user: { user_id: 'logout-user-1', user_type: UserType.PATIENT, session_id: 'logout-sess-1' },
          headers: {},
          socket: {},
        } as any,
        res,
        next,
      )
      await new Promise((resolve) => setImmediate(resolve))
      expect(resStream.end).toHaveBeenCalledTimes(1)
      expect(hasOpenNotificationStream('logout-user-1')).toBe(false)
      expect(tokenSpy).toHaveBeenCalledWith(
        { user_id: 'logout-user-1', session_id: 'logout-sess-1', is_active: true },
        { $set: { is_active: false } },
      )
    })
  })

  describe('5. DeviceToken session lifecycle & DELETE /api/devices', () => {
    test('declares session_id index and filters is_active: true on register/deactivate', async () => {
      expect(DeviceToken.schema.indexes()).toContainEqual([
        { user_id: 1, session_id: 1, is_active: 1 },
        expect.any(Object),
      ])

      const findOneAndUpdateSpy = jest.spyOn(DeviceToken, 'findOneAndUpdate').mockResolvedValueOnce({
        _id: 'tok-1',
        user_id: 'user-1',
        fcm_token: 'a'.repeat(30),
        platform: 'android',
        session_id: 'sess-1',
        is_active: true,
      } as any)
      const updateManySpy = jest.spyOn(DeviceToken, 'updateMany').mockResolvedValue({ modifiedCount: 1 } as any)

      await registerDeviceToken({
        userId: 'user-1',
        fcmToken: 'a'.repeat(30),
        platform: 'android',
        sessionId: 'sess-1',
      })

      expect(findOneAndUpdateSpy).toHaveBeenCalledWith(
        expect.any(Object),
        expect.objectContaining({
          $set: expect.objectContaining({ session_id: 'sess-1' }),
        }),
        expect.any(Object),
      )
      expect(updateManySpy).toHaveBeenCalledWith(
        { user_id: 'user-1', platform: 'android', is_active: true, fcm_token: { $ne: 'a'.repeat(30) } },
        { $set: { is_active: false } },
      )

      await deactivateDeviceTokensForSession('user-1', 'sess-1')
      expect(updateManySpy).toHaveBeenCalledWith(
        { user_id: 'user-1', session_id: 'sess-1', is_active: true },
        { $set: { is_active: false } },
      )

      await deactivateAllDeviceTokensForUser('user-1')
      expect(updateManySpy).toHaveBeenCalledWith(
        { user_id: 'user-1', is_active: true },
        { $set: { is_active: false } },
      )
    })

    test('deregisterDeviceByToken deactivates token owned by calling user', async () => {
      jest.spyOn(DeviceToken, 'findOneAndUpdate').mockResolvedValueOnce({ _id: 'tok-1', is_active: false } as any)
      const req: any = { user: { user_id: 'user-1' }, body: { fcm_token: 'b'.repeat(30) } }
      const res: any = { status: jest.fn().mockReturnThis(), json: jest.fn() }
      const next = jest.fn()

      deregisterDeviceByToken(req, res, next)
      await new Promise((resolve) => setImmediate(resolve))
      expect(res.status).toHaveBeenCalledWith(StatusCodes.OK)
      expect(next).not.toHaveBeenCalled()
    })
  })

  describe('6. Middleware DB redundancy', () => {
    test('AllowDoctor and AllowPatient skip User.findById when req.authUser matches', async () => {
      const findSpy = jest.spyOn(User, 'findById')
      const next = jest.fn()

      await AllowDoctor(
        { user: { user_id: 'doc-1', user_type: UserType.DOCTOR }, authUser: { _id: 'doc-1' } } as any,
        {} as any,
        next,
      )
      expect(next).toHaveBeenCalledTimes(1)
      expect(findSpy).not.toHaveBeenCalled()

      await AllowPatient(
        { user: { user_id: 'pat-1', user_type: UserType.PATIENT }, authUser: { _id: 'pat-1' } } as any,
        {} as any,
        next,
      )
      expect(next).toHaveBeenCalledTimes(2)
      expect(findSpy).not.toHaveBeenCalled()
    })
  })

  describe('7. Notifications & reconcile cooldown', () => {
    test('NotificationSchema declares compound user_id indexes', () => {
      const indexes = Notification.schema.indexes()
      expect(indexes).toContainEqual([{ user_id: 1, createdAt: -1 }, expect.any(Object)])
      expect(indexes).toContainEqual([{ user_id: 1, type: 1, createdAt: -1 }, expect.any(Object)])
    })

    test('getUserNotifications uses lean() and returns paginated data', async () => {
      const lean = jest.fn(async () => [{ _id: 'n1', title: 'Hello' }])
      jest.spyOn(Notification, 'find').mockReturnValue({
        sort: () => ({ skip: () => ({ limit: () => ({ lean }) }) }),
      } as any)
      jest.spyOn(Notification, 'countDocuments').mockResolvedValue(1)

      const res = await getUserNotifications('user-1')
      expect(lean).toHaveBeenCalledTimes(1)
      expect(res.notifications).toHaveLength(1)
      expect(res.pagination.total).toBe(1)
    })

    test('markNotificationRead preserves original read_at timestamp when already read', async () => {
      const originalReadAt = new Date('2026-01-01T00:00:00.000Z')
      jest.spyOn(Notification, 'findOneAndUpdate').mockResolvedValueOnce(null as any)
      jest.spyOn(Notification, 'findOne').mockResolvedValueOnce({
        _id: 'n1',
        is_read: true,
        read_at: originalReadAt,
      } as any)

      const result = await markNotificationRead('n1', 'user-1')
      expect(result?.read_at).toEqual(originalReadAt)
    })

    test('reconcileMissingPushOutboxes cools down failing notification so it does not starve window', async () => {
      __resetReconcileCooldownForTests()
      jest.spyOn(configService, 'isFeatureEnabled').mockResolvedValue(true)

      const findSpy = jest.spyOn(Notification, 'find').mockImplementation((() => ({
        sort: () => ({
          limit: () => ({
            select: () => ({
              lean: async () => [{
                _id: '507f1f77bcf86cd799439099',
                user_id: '507f1f77bcf86cd799439011',
                type: 'GENERAL',
                title: 't',
                message: 'm',
              }],
            }),
          }),
        }),
      })) as any)

      // Cause createPushDeliveryOutbox -> trustedParent -> Notification.findById to throw
      jest.spyOn(Notification, 'findById').mockImplementation(() => {
        throw new Error('transient db error')
      })

      const first = await reconcileMissingPushOutboxes(50)
      expect(first).toBe(0)

      // Second run excludes the cooled-down failing notification ID
      await reconcileMissingPushOutboxes(50)
      expect(findSpy).toHaveBeenLastCalledWith(
        expect.objectContaining({
          _id: { $nin: ['507f1f77bcf86cd799439099'] },
        }),
      )
      __resetReconcileCooldownForTests()
    })
  })

  describe('8. FileAsset allowMissing & fileUpload TTL/disposition', () => {
    test('resolveAssetDownloadUrl and resolveAssetDownloadUrls degrade missing to null when allowMissing is true, but still 403 cross-tenant', async () => {
      jest.spyOn(FileAsset, 'findOne').mockReturnValue({ lean: async () => null } as any)
      jest.spyOn(FileAsset, 'find').mockReturnValue({ lean: async () => [] } as any)

      const single = await resolveAssetDownloadUrl({
        fileAssetId: '507f1f77bcf86cd799439011',
        hospitalId: '507f1f77bcf86cd799439012',
        requesterHospitalId: '507f1f77bcf86cd799439012',
        ownerUserId: '507f1f77bcf86cd799439013',
        purpose: FileAssetPurpose.INR_REPORT,
        allowMissing: true,
      })
      expect(single).toBeNull()

      const batch = await resolveAssetDownloadUrls(
        [{
          fileAssetId: '507f1f77bcf86cd799439011',
          hospitalId: '507f1f77bcf86cd799439012',
          requesterHospitalId: '507f1f77bcf86cd799439012',
          ownerUserId: '507f1f77bcf86cd799439013',
          purpose: FileAssetPurpose.INR_REPORT,
        }],
        { allowMissing: true },
      )
      expect(batch).toEqual([null])

      // Cross-tenant STILL fails closed with 403 even with allowMissing: true
      await expect(resolveAssetDownloadUrl({
        fileAssetId: '507f1f77bcf86cd799439011',
        hospitalId: '507f1f77bcf86cd799439012',
        requesterHospitalId: '507f1f77bcf86cd799439099',
        ownerUserId: '507f1f77bcf86cd799439013',
        purpose: FileAssetPurpose.INR_REPORT,
        allowMissing: true,
      })).rejects.toMatchObject({ statusCode: StatusCodes.FORBIDDEN })
    })

    test('getDownloadUrl uses 900s TTL and sets safe ResponseContentDisposition and ResponseContentType', async () => {
      const actual = jest.requireActual<typeof import('@alias/utils/fileUpload')>('@alias/utils/fileUpload')
      const presigner = require('@aws-sdk/s3-request-presigner')
      const presignSpy = jest.spyOn(presigner, 'getSignedUrl').mockResolvedValueOnce('https://signed.example/report.pdf')

      const url = await actual.getDownloadUrl('reports/abc.pdf', 'test-bucket')
      expect(url).toBe('https://signed.example/report.pdf')
      expect(presignSpy).toHaveBeenCalledWith(
        expect.anything(),
        expect.objectContaining({
          input: expect.objectContaining({
            Bucket: 'test-bucket',
            Key: 'reports/abc.pdf',
            ResponseContentDisposition: 'inline',
            ResponseContentType: 'application/pdf',
          }),
        }),
        { expiresIn: 900 },
      )
    })
  })
})
