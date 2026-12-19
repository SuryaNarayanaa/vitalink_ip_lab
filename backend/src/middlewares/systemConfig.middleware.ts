import { NextFunction, Request, Response } from 'express'
import { StatusCodes } from 'http-status-codes'
import { DEFAULT_FEATURE_FLAGS, getSystemConfig } from '@alias/services/config.service'
import { clearPreloadedAuth, preloadAuthAndSystemFlags } from '@alias/middlewares/authProvider.middleware'

// Exact bootstrap endpoints only. Every route keeps its authentication and RBAC.
const CONTROL_PLANE_PATHS = new Set([
  '/admin/config/presentation/assets', '/app-properties', '/admin/config/presentation', '/admin/config', '/admin/access/me', '/health', '/health/live', '/health/ready',
  '/auth/login', '/auth/login/otp/verify', '/auth/login/otp/resend',
  '/auth/login/totp/verify', '/auth/login/totp/enroll/setup', '/auth/login/totp/enroll/activate',
  '/auth/refresh', '/auth/revoke', '/auth/logout', '/auth/me', '/auth/change-password',
  '/auth/admin/mfa/totp/setup', '/auth/admin/mfa/totp/status', '/auth/admin/mfa/totp/activate',
])

export const isControlPlaneRequest = (path: string) =>
  (/^\/api(?:\/v\d+)?\/app-properties\/assets\/[a-f0-9]{64}$/.test(path) || /^\/app-properties\/assets\/[a-f0-9]{64}$/.test(path)) ||
  CONTROL_PLANE_PATHS.has(path.toLowerCase().replace(/^\/api(?:\/v\d+)?(?=\/)/, '').replace(/\/$/, ''))

export const isPatientRegistrationRequest = (method: string, path: string) =>
  method === 'POST' && (/\/admin\/patients$/.test(path) || /\/doctors\/patients$/.test(path))

function readFeatureFlag(
  featureFlags: Map<string, boolean> | Record<string, boolean> | undefined,
  feature: keyof typeof DEFAULT_FEATURE_FLAGS,
): boolean {
  if (featureFlags instanceof Map) {
    return featureFlags.get(feature) ?? DEFAULT_FEATURE_FLAGS[feature]
  }
  if (featureFlags && typeof featureFlags === 'object' && feature in featureFlags) {
    return Boolean(featureFlags[feature])
  }
  return DEFAULT_FEATURE_FLAGS[feature]
}

export const enforceSystemFeatureFlags = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const isControlPlane = isControlPlaneRequest(req.path)
    const isPatientRegistration = isPatientRegistrationRequest(req.method, req.path)
    if (isControlPlane && !isPatientRegistration) {
      next()
      return
    }

    // Fuse the authoritative SystemConfig read with authentication into one DB
    // round trip when a valid Bearer JWT is present. Fall back to getSystemConfig
    // when unauthenticated, when the user is absent, or before config init.
    const preloaded = await preloadAuthAndSystemFlags(req)
    const featureFlags = preloaded
      ? preloaded.featureFlags
      : (await getSystemConfig()).feature_flags

    if (!isControlPlane && readFeatureFlag(featureFlags, 'maintenance_mode')) {
      clearPreloadedAuth(req)
      res.status(StatusCodes.SERVICE_UNAVAILABLE).json({
        success: false,
        message: 'The service is temporarily unavailable for maintenance.',
      })
      return
    }

    if (isPatientRegistration && !readFeatureFlag(featureFlags, 'patient_registration_enabled')) {
      clearPreloadedAuth(req)
      res.status(StatusCodes.SERVICE_UNAVAILABLE).json({
        success: false,
        message: 'Patient registration is currently disabled.',
      })
      return
    }

    next()
  } catch (error) {
    clearPreloadedAuth(req)
    next(error)
  }
}
