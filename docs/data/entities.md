# Entity and collection catalog

The catalog covers every Mongoose model exported by `backend/src/models/index.ts`. HTML markers are intentional: the entity-coverage validator compares them with implemented model names.

## Identities and profiles

<!-- model: User -->
### `User` / `users`

Authentication identity for every role. Key fields are unique `login_id`, hashed `password` and per-user `salt`, `user_type`, unique role-specific `profile_id`, optional `preferred_locale` (`en`, `ta`, `kn`, `ml`, `te`, `hi` for non-admin accounts), active/security/password/lockout state, doctor-operation lease/fence, password history, and encrypted administrator TOTP state. The TOTP subdocument tracks separate login and sensitive-action replay time steps. Timestamps are enabled. Indexes cover login/profile uniqueness and `locked_until`.

<!-- model: AdminProfile -->
### `AdminProfile` / `adminprofiles`

Administrator identity projection with `name`, compatibility `permission`, fixed `admin_role`, and optional indexed `hospital_id`. A Hospital Admin requires tenant scope at the service layer; Application Admin and Auditor are global.

<!-- model: DoctorProfile -->
### `DoctorProfile` / `doctorprofiles`

Doctor name, department, primary contact, phone verification state, profile-image object key and `FileAsset` reference, hospital, and lifecycle fence. The hospital and phone/account relationship is revalidated by services rather than inferred from this document alone.

<!-- model: PatientProfile -->
### `PatientProfile` / `patientprofiles`

Primary clinical document. It embeds demographics and next of kin (with `next_of_kin` `maxlength` constraints: `name` 200, `relation` 100, `phone` 30), medical configuration (`target_inr.min` and `target_inr.max` bounded to `> 0` and `<= 20` with `min < max` enforced by validator and `pre('validate')` hook), medical history, seven-day dosage schedule (`DosageScheduleSchema`, each daily dose bounded to `0..100` mg/day), INR history, health logs, account/assignment-conflict state, profile-image metadata, file-operation leases, and purge progress. References include `hospital_id`, assigned doctor `User._id`, and file assets. `login_id`/OP number remains on `User`, not this profile. Compound indexes `{ assigned_doctor_id: 1, hospital_id: 1, account_status: 1 }` and `{ account_status: 1, hospital_id: 1 }` support tenant-scoped roster and status queries.

INR history entries now optionally persist `review_status` (`pending` or `reviewed`), `reviewed_at`, and `reviewed_by` referencing the doctor User. New uploads explicitly set pending. Historical entries without a status remain unknown; notes and notification reads are not proof of review. No default or retrospective migration labels older reports reviewed.

## Authentication and delivery factors

<!-- model: AuthSession -->
### `AuthSession` / `authsessions`

Revocable session family with user/type/security generation, unique access token ID, unique current refresh hash, hidden refresh-hash history for reuse detection, sliding access expiry, absolute refresh expiry, revocation metadata, IP/user-agent, and usage time. TTL removes rows at `expires_at`.

The authenticated owner can list active rows and revoke one by ID. The API projects only device, activity, expiry, and current-session metadata; it never exposes token hashes.

<!-- model: OtpChallenge -->
### `OtpChallenge` / `otpchallenges`

Doctor/patient first-login SMS verification challenge. It binds the password-authenticated user, role, profile, security generation, hashed phone, provider state, attempts, resend reservations, expiry, terminal status, and later `purge_at`. TTL retention is 30 days by default.

<!-- model: AdminMfaChallenge -->
### `AdminMfaChallenge` / `adminmfachallenges`

Administrator authenticator challenge bound to factor and user security generations. It records expiry, attempts, outcome, verification time, metadata, and a later 30-day default purge boundary. The Atlas auth migration creates a partial unique index for pending challenges. Firestore stores a sparse unique `pending_user` ObjectId only while pending. Status changes release or reclaim it atomically.

<!-- model: DeviceToken -->
### `DeviceToken` / `devicetokens`

Current ownership of an FCM token, platform (`android`, `ios`, `web`), optional app version, optional `session_id` (binding the token to the `AuthSession` that registered it for session-scoped cleanup on logout/revocation), active state, and refresh time. `fcm_token` is globally unique; registration transfers the physical token to its current user. Indexes cover `{ fcm_token: 1 }` (unique), `{ user_id: 1, is_active: 1 }`, and `{ user_id: 1, session_id: 1, is_active: 1 }`.

## Tenancy, files, and billing

<!-- model: Hospital -->
### `Hospital` / `hospitals`

Tenant anchor with unique uppercase code, name, location, admin email, status, accepting-assignment flag, explicit lifecycle state, generation, lease, and extensible metadata. Status/time and location indexes support administrative queries.

<!-- model: FileAsset -->
### `FileAsset` / `fileassets`

Authorization and integrity metadata for stored clinical and profile objects: hospital, owner, optional patient context, purpose, `storage_provider` (`S3_COMPATIBLE` default for Filebase or `GCS` for Google Cloud Storage), bucket/key, original name, detected MIME, byte size, SHA-256, status, creator, failure/deletion, and future retention eligibility. `(bucket, object_key)` is unique and tenant/owner/patient lookup indexes are present. Runtime reads, compensations, and purges verify that the stored `storage_provider` matches the active bucket configuration before accessing object storage.

<!-- model: Invoice -->
### `Invoice` / `invoices`

Hospital billing document with unique invoice number, `YYYY-MM` billing period, plan, non-negative amount, status, issue/due dates, and provider/session metadata. Atlas uses partial uniqueness on `(hospital_id, billing_period)`. In Firestore the sparse unique `period_slot` contains the hospital ObjectId in hex, a colon and the billing month. Legacy records without a period omit the field.

## Notifications and audit

<!-- model: Notification -->
### `Notification` / `notifications`

In-app user notification with type, priority, title/message/data (including optional `template_key` and template parameters for client re-rendering when users switch languages), read state, action URL, optional idempotent `reminder_key`, push intent/cancellation markers, clinical delivery validity, and optional expiry (`expires_at`, set to 90 days by scheduled `DOSAGE_REMINDER` and clinical reminder jobs). TTL (`{ expires_at: 1 }`), user inbox (`{ user_id: 1, createdAt: -1 }`, `{ user_id: 1, type: 1, createdAt: -1 }`, `{ user_id: 1, is_read: 1, createdAt: -1 }`), reminder uniqueness, and outbox-repair indexes are defined.

<!-- model: NotificationDelivery -->
### `NotificationDelivery` / `notificationdeliveries`

Durable push outbox linked to notification and user. It stores channel/provider/recipient policy, status, attempts/backoff, worker and recovery leases, irreversible provider handoff, per-device successes, sanitized error, unique idempotency key, generic provider payload, clinical validity, and retention expiry.

<!-- model: AuditLog -->
### `AuditLog` / `auditlogs`

Actor, role, enumerated action, description, resource, before/after data, request metadata, success and sanitized failure detail. Immutable `event_hospital_id` determines tenant visibility. `actor_hospital_id`, `actor_role`, `resource_hospital_id`, and `scope_version` snapshot available event context; `user_id` identifies the actor. The compound `{ event_hospital_id: 1, createdAt: -1, _id: -1 }` index supports tenant history pagination. Other indexes support actor, action, resource, outcome, and normalized-login/IP investigation. Missing scope remains platform-only, including historical rows and unresolved events. No TTL is defined.

## Authorization and runtime configuration

<!-- model: AdminRolePolicy -->
### `AdminRolePolicy` / `adminrolepolicies`

One document per fixed administrator role. It holds a fully validated namespaced capability object, protected flag, schema version, optimistic `policy_version`, updater, and reason. `role_key` is unique/immutable and the Application Admin policy must remain protected.

<!-- model: AdminRolePolicyRevision -->
### `AdminRolePolicyRevision` / `adminrolepolicyrevisions`

Append-only before/after capability snapshot with consecutive versions, actor, reason, affected active account count, request correlation ID, and optional restored-from revision. `(role_key, new_policy_version)` is unique; update middleware rejects modifications.

<!-- model: RoleDefinition -->
### `RoleDefinition` / `roledefinitions`

Legacy role catalog containing unique role key, label, color, and permission map. Read compatibility remains; the legacy write endpoint is retired and returns `410 Gone` in favor of V2 policies.

<!-- model: SystemConfig -->
### `SystemConfig` / `systemconfigs`

One active runtime configuration with INR critical thresholds, session timeout, compatibility rate-limit settings, and feature flags (`maintenance_mode`, `patient_registration_enabled`, `notifications_enabled`). Atlas uses a partial unique index on active documents. Firestore uses sparse unique `active_slot`, set to true for the active record and omitted for inactive records.

## Native collection

### `system_counters`

`admin.service.ts` directly accesses this collection to allocate hospital codes atomically. Documents have a string `_id` such as `hospital_code` and numeric `value`. It is intentionally not part of the Mongoose model marker comparison.

## Embedded patient structures

| Structure | Important fields |
| --- | --- |
| Demographics | name, bounded integer age (1..120), gender, phone verification, next of kin (bounded lengths: name 200, relation 100, phone 30) |
| Medical configuration | diagnosis, therapy drug/start, target INR min/max (0 < min < max <= 20), next review, instructions, taken-dose dates |
| Medical history | diagnosis and duration value/unit |
| Weekly dosage | Monday through Sunday finite numbers bounded to 0..100 mg/day |
| INR history | test/upload dates, INR value, critical flag, storage key/FileAsset, notes |
| Health logs | date, enumerated type, optional canonical `symptom_codes` (for `SIDE_EFFECT`), description, feedback |
| Assignment conflict | detected time, attempted/previous doctor and bounded reason |
| File lifecycle | short upload leases and durable purge state/execution/lease/error |

## Retention implemented in schemas

| Collection | Implemented TTL |
| --- | --- |
| `authsessions` | `expires_at` |
| `otpchallenges` | `purge_at` |
| `adminmfachallenges` | `purge_at` |
| `notifications` | optional `expires_at` |
| `notificationdeliveries` | required `expires_at` based on configured retention days |

Audit logs, file assets, inactive users/profiles, policy revisions, invoices, and hospitals have no schema TTL. Their retention requirements are unconfirmed.

## Public presentation configuration

<!-- model: AppProperties -->
### `AppProperties` / `appproperties`

Global singleton with string `_id=global`, integer edit `version`, monotonic `published_revision`, draft and published string override maps, last `updated_by` User reference, and timestamps. Embedded history retains the latest 20 publication snapshots with actor, time and optional restored-from revision. Draft/publish/rollback use one `_id` plus expected-version conditioned MongoDB update. Only MongoDB's built-in unique `_id` index is needed. Public reads project merged defaults and published values only. Management lazily creates the singleton.

<!-- model: BrandAsset -->
### `BrandAsset` / `brandassets`

Public branding image with SHA-256 string `_id`, validated PNG/JPEG `content_type`, binary `bytes` excluded from default selection, `created_by` User reference and timestamps. Maximum 512 KiB and 2048 pixels per side. Built-in unique `_id` makes repeated uploads idempotent. Read endpoint explicitly selects bytes and emits immutable public image responses. Separate from private tenant-scoped FileAsset records. No automatic upload cleanup is implemented.
