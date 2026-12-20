# Authentication and authorization design

## Identity model

Every actor has a `User` identity and one role-specific profile. `user_type` is `ADMIN`, `DOCTOR`, or `PATIENT`; `profile_id` uses a Mongoose `refPath`. Account activity, hospital state, password policy, persisted session state, and `security_version` all participate in authorization.

## Password authentication

- Passwords are salted and hashed in a Mongoose pre-validation hook using the backend password utilities.
- Current input policy requires at least eight characters with uppercase, lowercase, digit, and special character; `POST /auth/change-password` additionally caps password inputs at 1024 characters.
- Recent salted hashes are retained in hidden password history; the configured default history count is five.
- Password expiry defaults to 90 days; forced/expired password state limits allowed routes to identity and password/MFA recovery surfaces.
- Failed credentials update per-account lockout state. Defaults are five failures and a 15-minute lock window. `POST /auth/change-password` also checks account lockout (`423 Locked`) and records failed current-password attempts toward the lockout budget.
- Login endpoints and `POST /auth/change-password` use IP rate limiting (`authLimiter`, `429 Too Many Requests`) outside development/test.

## Multi-factor paths

### Doctor and patient phone OTP

When the primary phone's verification status is `PENDING`, password acceptance creates a challenge bound to the user, role, profile, phone hash, and current security generation. Twilio Verify sends/checks the SMS code. Attempts, resend limits, cooldown, expiry, provider reservation, and terminal retention are persisted. Challenge issuance and verification enforce per-account lockout (`423 Locked`) and active hospital access (`403 Forbidden`), count genuine wrong OTP codes (including the final wrong attempt that transitions `PENDING -> LOCKED`, without double-counting already-locked challenges) toward account lockout, and revalidate account and hospital eligibility before marking the phone verified and issuing a session.

Changing a primary phone resets verification to `PENDING`; a new OTP is required. The source does not implement an OTP bypass for test accounts.

### Administrator TOTP

Administrator secrets are generated locally and encrypted at rest with `ADMIN_TOTP_ENCRYPTION_KEY`. Pending and active secret material use separate encrypted slots. Challenges bind the account security generation and factor generation. Separate last-used time steps prevent replay within login challenges and within sensitive-action verification.

Production/staging policy can require an unenrolled administrator to complete password-bound setup and activation before a session is issued. Flutter login consumes `TOTP_ENROLLMENT_REQUIRED`, calls the unauthenticated enrollment setup and activate routes, and stores the issued session. Authenticated setup/status/activate endpoints support normal in-session account-security management.

Sensitive administrator writes require action-local step-up verification. Creating or updating an administrator account, resetting its authenticator, and writing or restoring a role policy require `X-Step-Up-Password` and `X-Step-Up-Totp` on the mutation request, including compatibility aliases. The server checks the current password, account lockout, and active authenticator factor, then atomically consumes the TOTP time step before the write handler runs. A code cannot approve a later request or a second write. Failed checks count toward account lockout. An administrator without an enabled authenticator must enroll it before using these writes.

## Session design

1. Successful authentication creates an `AuthSession` document.
2. The access token is a shared-secret-signed JWT containing user ID/type, session ID, and access token ID.
3. The refresh token is a 48-byte opaque random value. Only its SHA-256 hash is stored.
4. Every protected request verifies the JWT and then checks the current user, exact active session, security generation, access/absolute expiry, role, account state, hospital state, and password policy in a single live MongoDB aggregation (`User` joined to `AuthSession` and the role-specific profile plus active `Hospital`, with fail-closed `ObjectId` type checks; for `ADMIN`, the aggregation also joins the live `AdminRolePolicy` so `resolveAdminAccessContext` validates persisted V2 capabilities without extra round trips). On non-control-plane routes carrying a valid Bearer JWT, `enforceSystemFeatureFlags` fuses the live `SystemConfig` lookup into that same round trip and hands the uncached request-scoped result to `authenticate` via a private `WeakMap` (cleared immediately if maintenance mode or patient-registration gating rejects the request with `503`). Neither session, hospital, role-policy, nor feature-flag decisions are cached across requests; control-plane routes skip unnecessary `maintenance_mode` database lookups. `authenticate` attaches the validated `hospital_id` (and live admin snapshot for `ADMIN`) to `req.authUser` for request-scoped reuse so controllers and RBAC middleware do not re-query the caller's profile.
5. Session creation (`createAuthSession`) fuses its pre-persistence user/hospital/session-timeout eligibility check and post-persistence revocation fence into one live aggregation each, and `POST /auth/login` fuses doctor/patient hospital and phone-verification lookups alongside single-query populated user loading and audit-scope reuse. Refresh (`refreshAuthSession`) joins `AuthSession`, `User`, and `SystemConfig` in one read before rechecking active hospital access and atomically rotating both the access token ID and refresh hash; reuse of a previous hash revokes the current family.
6. Logout, credential change/reset, MFA reset, account disablement, session revocation, refresh-token reuse revocation, and security-version changes revoke or invalidate sessions, immediately evict matching SSE notification streams (locally and across replicas via Redis pub/sub), and deactivate session-bound (or all user) `DeviceToken` push tokens. Clients can also explicitly deregister a physical token via `DELETE /api/devices` with `{ fcm_token }`.
7. Buffered non-`/auth/` JSON `GET` responses of at least 1 KB are gzip-compressed (`compressJsonResponses`) when the client advertises `Accept-Encoding: gzip`, setting `Vary: Accept-Encoding` and preserving `Cache-Control: no-store`. Responses under `/auth/*`, SSE `text/event-stream` responses, and responses carrying a strong `ETag` are never compressed.

The administrator sidebar includes Personal Security for every administrator role, independently of platform and tenant management capabilities. Administrators, including App Admins, can open **Personal Security > Change password** to reach the authenticated `/change-password` screen. Enter the current password, new password, and confirmation. The existing `POST /auth/change-password` endpoint enforces password policy and invalidates existing sessions; after saving, sign in again with the new password. The password control remains available even if MFA status fails to load.

`GET /auth/sessions` returns up to 100 active sessions owned by the caller, with the current session identified. `DELETE /auth/sessions/{id}` revokes only an active session owned by the caller. The Personal Security screen shows device, last use, and IP details and can revoke a selected session. Revoking the current session clears local authentication state and returns to sign-in.

Notification stream tickets explicitly pin `HS256` in `jwt.sign`/`jwt.verify` (`notification-stream-ticket.service.ts`). Access-token helpers in `jwt.utils.ts` do not yet explicitly pin a JWT algorithm; pinning access-token verification remains a recommended hardening item.

## Role and relationship authorization

- `authenticate` establishes a request-scoped user snapshot.
- `AllowPatient`, `AllowDoctor`, or `authorize([ADMIN])` enforce coarse role boundaries.
- Patient services restrict access to the current user's profile.
- Doctor services enforce assignment and same-hospital eligibility for patient data.
- Administrator routes resolve persisted V2 capabilities and scope, then require global/tenant and mutation policy.
- Files are authorized through the owning domain record plus `FileAsset` owner, tenant, purpose, status, and patient context.
- SSE accepts either a bearer header (which also enforces active hospital access via `hasHospitalAccess`) or a 30-second single-use `HS256`-pinned ticket bound to user, role, session, access token ID, and security generation. Active SSE connections track session ID, security version, and expiry (evicting expired streams on heartbeat and immediately closing streams on logout, session revocation, or password change, propagated across replicas over Redis pub/sub). Per-IP SSE concurrency is bounded by `MAX_STREAMS_PER_IP` (default `50`).

## Client token handling

Flutter uses `flutter_secure_storage` through `SecureStorage`. The API client adds bearer tokens, serializes concurrent refresh through one pending future, rotates stored tokens only if the local session generation is unchanged, retries the original request once, and redirects to login only for confirmed invalid/revoked session outcomes.

Password-policy `403` responses with the exact messages `Password has expired. Change your password before continuing.` or `Password change is required before continuing.` do not clear the session. The client calls the allowed recovery read `GET /auth/me`, persists `must_change_password`, and routes to the existing change-password screen. Other `403` responses remain capability/tenant denials. The backend does not emit a separate machine code for this gate; if a future payload includes `details.code`, the client can honor it without dropping the current message match.

Invalid authenticator codes remain on the login challenge form. The client prefers `details.code = INVALID_TOTP` when present and otherwise matches the documented `Invalid TOTP code` message. HTTP `410` on a challenge is treated as an expired sign-in step on that form only; it does not globally force logout, because `410` is also used for retired authenticated routes.

Browser `EventSource` cannot add an Authorization header, so Flutter web obtains a short-lived stream ticket before opening the SSE URL. Query logging redacts `ticket`, and Nginx logs `$uri` rather than `$request_uri`.
