# Security controls and trust boundaries

## Trust-boundary diagram

```mermaid
flowchart LR
    subgraph Device["Untrusted user device/browser"]
        Flutter["Flutter client and local secure storage"]
    end
    subgraph Edge["Deployment edge"]
        Nginx["Nginx rate limit and proxy"]
    end
    subgraph App["VitaLink application trust domain"]
        API["Express API and workers"]
        Redis["Redis/BullMQ"]
        Mongo["MongoDB operational data"]
    end
    subgraph Providers["External provider trust domains"]
        Twilio["Twilio Verify"]
        S3["Object storage<br/>GCS or Filebase S3"]
        Firebase["Firebase Messaging"]
        Payment["Configured payment provider"]
        Scanner["Configured malware scanner"]
        Loki["Optional Loki"]
    end

    Flutter -->|"credentials, bearer token, multipart, SSE ticket"| Nginx
    Nginx -->|"forwarded HTTP request"| API
    API -->|"validated persistence"| Mongo
    API -->|"jobs, counters, pub/sub, ticket state"| Redis
    API -->|"phone and code"| Twilio
    API -->|"authorized file bytes/objects"| S3
    API -->|"event-specific PHI-free push"| Firebase
    API <-->|"checkout and signed webhook"| Payment
    API -->|"file bytes when enabled"| Scanner
    API -->|"sanitized logs when configured"| Loki
```

## Implemented control matrix

| Threat/boundary | Implemented controls | Residual limitation |
| --- | --- | --- |
| Untrusted HTTP input | Zod validation, strict objects on sensitive schemas, JSON/upload limits, timeouts, centralized errors | OpenAPI schemas do not prove every runtime response branch |
| Cross-site/browser access | Explicit CORS allowlist in production, Helmet headers | Checked-in Nginx TLS is not active; actual TLS termination is unknown |
| Credential attack | Salted hashes, password policy/history/expiry, max password length (1024), account lockout (login, OTP final-attempt accounting, and `POST /auth/change-password`), IP `authLimiter` on login and `change-password`, SMS OTP/admin TOTP with hospital-access checks | Access-token JWT helpers (`jwt.utils.ts`) do not explicitly pin an algorithm (stream tickets pin `HS256`); operational secret rotation is not documented |
| Stolen token | Persisted revocable session, access token ID, refresh rotation/reuse detection, security generations, account/hospital checks, immediate SSE stream eviction (local + Redis pub/sub cross-replica) and session-bound `DeviceToken` deactivation on logout/revocation/password change, `DELETE /api/devices` token deregistration | Access/refresh compromise response still depends on logs and operator action for non-admin users without a session-management UI |
| Tenant data exposure | Hospital anchors, request-scoped admin scope, capability gates, clinical relationship checks, tenant-scoped file metadata, `Cache-Control: no-store` on clinical/profile responses, stripping of internal operational fields (`security_version`, lock/fence/lease/purge metadata) | Some legacy records require backfills before strict anchors exist |
| File attack | MIME allowlists (including `image/jpg` for reports/avatars), size/field/file count limits, magic-byte validation, SHA-256, UUID keys, fail-closed scanner when enabled (defaults on in prod/staging; `422` infected / `503` unavailable), presigned PHI download URLs tightened to 900s (15 min) with `ResponseContentDisposition`/`ResponseContentType`, provider-checked bucket parity (`checkedBucket`), GCS soft-delete purge guard, compensation | `deploy/gcp/release.sh` currently sets `MALWARE_SCAN_ENABLED=false` until an HTTPS scanner service is deployed; local/dev scanner also defaults off |
| Metrics exposure | Optional Prometheus endpoint (`METRICS_ENABLED=true`) binds loopback `127.0.0.1:8080/metrics` only (separate from API port `3000`) and exports only `status_class` histogram labels | Live Managed Prometheus ingestion and Grafana authentication are configured outside application code |
| SSE token leakage/replay | 30-second `HS256`-pinned ticket, single-use JTI, session/token/security binding, Bearer-path hospital-access check, immediate eviction on logout/revocation/password change (with Redis pub/sub cross-replica close), configurable `MAX_STREAMS_PER_IP` (default 50), query redaction | Process-local degraded ticket registry and stream close are per replica if Redis is unavailable |
| Notification privacy | Recipient eligibility checks, validity deadline, durable cancellation, event-specific PHI-free push copy (`buildSafePushPayload`, opaque `notification_id` data only), session-bound `DeviceToken` ownership and cleanup | Firebase remains an external processor; formal data-processing terms are not in source |
| Payment forgery/replay | HTTPS provider URL requirement, server-owned amount/currency, HMAC payload, timing-safe compare, five-minute skew, provider event/session checks, idempotent settlement | Provider identity, key rotation, reconciliation job, and dispute process are unconfirmed |
| Audit/log leakage | Audit body allowlists, minimized tenant-scoped `AuditLog` coverage across mutating doctor portal endpoints (patient create, reassign, dosage, report review/update, review-date config, instructions, profile, profile-pic), sanitized errors, structured log-key/text redaction, access-log route templates with only numeric page/limit values, no raw Nginx query string | Audit rows are written after most mutations; failure is surfaced as `audit_recorded:false`, so monitoring must detect gaps |
| Multi-instance races | Mongo transactions, unique/partial indexes, optimistic policy versions, leases/fences, Redis atomic Lua, idempotency keys | Mongo transactions require replica-set capability; live topology is unconfirmed |
| Dependency/config failure | Production/staging required-variable checks and readiness detail | No secret manager, SBOM, signing, runtime scanner, or automated rotation is defined |

## Sensitive data handling

Clinical and contact data are stored in MongoDB and report objects in private object storage (Google Cloud Storage when `GCS_BUCKET` is configured, or S3-compatible Filebase). The application avoids patient names and detailed clinical content in provider push bodies, excludes request paths, identifiers, and query strings from Prometheus metrics, redacts known sensitive log keys, and authorizes file reads before issuing short-lived URLs. Source does not define encryption-at-rest settings for MongoDB, Redis, object storage, backups, or provider accounts; those are deployment responsibilities and open questions.

## Control plane

Maintenance mode blocks non-control-plane requests. Authentication, health, and system configuration remain available so operators can recover. Patient registration and notifications have separate feature flags. This is an application control, not a substitute for edge isolation or an incident-management process.

## Recommended, not implemented

- Enable and verify TLS with HSTS at the real public edge.
- Pin accepted JWT algorithms and document key rotation.
- Define backup encryption, restore tests, RPO/RTO, audit retention, and breach response.
- Add alerting for readiness failure, audit gaps, lockout spikes, dead letters, Redis degradation, scanner failures, provider webhooks, and cross-tenant denials.
- Add dependency/SBOM/container scanning and signed provenance to release workflows.

## Audit tenant boundary and request logs

Tenant audit history is filtered by immutable event hospital, never by current actor membership. Unscoped rows remain visible to platform audit readers only. Platform hospital changes therefore appear in the affected tenant history even when the actor is a global administrator. Actor user IDs remain stable; populated display information can reflect later account edits.

Morgan formats matched route templates and numeric `page`/`limit` parameters. Raw paths, path identifiers, search terms, unknown query values, and unmatched URLs are omitted before formatting. Request IDs remain available for correlation. This controls application access logs; it does not rewrite older logs or prove external transport/proxy retention policies.
