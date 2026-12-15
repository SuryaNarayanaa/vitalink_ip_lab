import { z } from 'zod'

export const loginSchema = z.object({
  body: z.object({
    login_id: z
      .string()
      .trim()
      .min(1, 'Login ID is required')
      .max(254, 'Login ID is too long'),
    password: z
      .string()
      .min(1, 'Password is required')
      .max(1024, 'Password is too long'),
  }).strict(),
  query: z.object({}).optional(),
  params: z.object({}).optional(),
})

export type LoginInput = z.infer<typeof loginSchema> 

export const verifyLoginOtpSchema = z.object({
  body: z.object({
    challenge_id: z.string().regex(/^[a-f\d]{24}$/i, 'Challenge ID must be a valid ObjectId'),
    code: z.string().regex(/^\d{6}$/, 'OTP code must be 6 digits'),
  }).strict(),
  query: z.object({}).optional(),
  params: z.object({}).optional(),
})

export type VerifyLoginOtpInput = z.infer<typeof verifyLoginOtpSchema>

export const resendLoginOtpSchema = z.object({
  body: z.object({
    challenge_id: z.string().regex(/^[a-f\d]{24}$/i, 'Challenge ID must be a valid ObjectId'),
  }).strict(),
  query: z.object({}).optional(),
  params: z.object({}).optional(),
})

export type ResendLoginOtpInput = z.infer<typeof resendLoginOtpSchema>

export const verifyLoginTotpSchema = z.object({
  body: z.object({
    challenge_id: z.string().regex(/^[a-f\d]{24}$/i, 'Challenge ID must be a valid ObjectId'),
    code: z.string().regex(/^\d{6}$/, 'TOTP code must be 6 digits'),
  }).strict(),
  query: z.object({}).optional(),
  params: z.object({}).optional(),
})

export type VerifyLoginTotpInput = z.infer<typeof verifyLoginTotpSchema>

export const refreshTokenSchema = z.object({
  body: z.object({
    refresh_token: z.string().min(1, 'Refresh token is required').max(4096, 'Refresh token is too long'),
  }).strict(),
  query: z.object({}).optional(),
  params: z.object({}).optional(),
})

export type RefreshTokenInput = z.infer<typeof refreshTokenSchema>

export const revokeTokenSchema = z.object({
  body: z.object({
    refresh_token: z.string().min(1, 'Refresh token is required').max(4096, 'Refresh token is too long'),
  }).strict(),
  query: z.object({}).optional(),
  params: z.object({}).optional(),
})

export type RevokeTokenInput = z.infer<typeof revokeTokenSchema>

export const activateAdminTotpSchema = z.object({
  body: z.object({
    code: z.string().regex(/^\d{6}$/, 'TOTP code must be 6 digits'),
  }),
  query: z.object({}).optional(),
  params: z.object({}).optional(),
})

export const enrollAdminTotpSetupSchema = z.object({
  body: z.object({
    challenge_id: z.string().regex(/^[a-f\d]{24}$/i, 'Challenge ID must be a valid ObjectId'),
  }).strict(),
  query: z.object({}).optional(),
  params: z.object({}).optional(),
})

export type EnrollAdminTotpSetupInput = z.infer<typeof enrollAdminTotpSetupSchema>

export const enrollAdminTotpActivateSchema = z.object({
  body: z.object({
    challenge_id: z.string().regex(/^[a-f\d]{24}$/i, 'Challenge ID must be a valid ObjectId'),
    code: z.string().regex(/^\d{6}$/, 'TOTP code must be 6 digits'),
  }).strict(),
  query: z.object({}).optional(),
  params: z.object({}).optional(),
})

export type EnrollAdminTotpActivateInput = z.infer<typeof enrollAdminTotpActivateSchema>

export type ActivateAdminTotpInput = z.infer<typeof activateAdminTotpSchema>

const strongPasswordSchema = z
  .string()
  .min(8, 'Password must be at least 8 characters')
  .max(1024, 'Password is too long')
  .regex(/[A-Z]/, 'Password must contain at least one uppercase letter')
  .regex(/[a-z]/, 'Password must contain at least one lowercase letter')
  .regex(/[0-9]/, 'Password must contain at least one digit')
  .regex(/[^A-Za-z0-9]/, 'Password must contain at least one special character')

export const changePasswordSchema = z.object({
  body: z
    .object({
      current_password: z.string().min(1, 'Current password is required').max(1024, 'Password is too long'),
      new_password: strongPasswordSchema,
    })
    .strict()
    .refine((data) => data.current_password !== data.new_password, {
      message: 'New password must be different from current password',
      path: ['new_password'],
    }),
  query: z.object({}).optional(),
  params: z.object({}).optional(),
})

export type ChangePasswordInput = z.infer<typeof changePasswordSchema>


