# Architecture Decision Records

These records use MADR headings. They document important decisions already embodied in source; they do not claim the original decision date or meeting history.

| ADR | Status | Decision |
| --- | --- | --- |
| [0001](0001-versioned-rest-api.md) | Accepted, retrospective | Canonical `/api/v1` with temporary legacy `/api` mount |
| [0002](0002-mongodb-mongoose.md) | Accepted, retrospective | MongoDB/Mongoose operational persistence |
| [0003](0003-revocable-jwt-sessions.md) | Accepted, retrospective | JWT access plus persisted revocable sessions and rotating opaque refresh tokens |
| [0004](0004-persisted-admin-rbac.md) | Accepted, retrospective | Fixed administrator roles with persisted capability policy |
| [0005](0005-tenant-scoped-file-assets.md) | Accepted, retrospective | Server-mediated S3 storage with tenant-scoped FileAsset metadata |
| [0006](0006-durable-notification-delivery.md) | Accepted, retrospective | MongoDB outbox with Redis/BullMQ delivery and recovery |
| [0007](0007-blue-green-deployment.md) | Accepted for checked-in EC2 path | Nginx blue-green API slots on Docker Compose |
| [0008](0008-single-use-sse-tickets.md) | Accepted, retrospective | Short-lived, single-use, session-bound SSE tickets for EventSource |
| [0009](0009-lifecycle-and-event-audit-boundaries.md) | Accepted | Transactional account status, independent hospital access, and immutable audit event scope |
| [0010](0010-action-local-admin-step-up.md) | Accepted | Request-local password and TOTP verification for sensitive admin writes, plus caller-owned session revocation |
| [0011](0011-backend-only-atlas-compose.md) | Redis placement partially superseded by ADR-0012 | Single backend container with hosted MongoDB Atlas and runtime-only credentials |
| [0012](0012-containerized-redis-for-standalone-backend.md) | Accepted for standalone Compose | Persistent Redis container alongside the backend, with hosted Atlas and health-gated startup |
| [0013](0013-time-limited-development-audit-exception.md) | Accepted; exception expires 2026-11-10 | Strict production audit plus full-tree audit with a bounded exception for unpatched development parser paths |

| [0015](0015-doctor-attention-and-review-state.md) | Accepted for local implementation | Explainable doctor attention, explicit report review, and dose recording history |

| [0016](0016-runtime-presentation-properties.md) | Accepted for local implementation | Versioned presentation properties, offline defaults, publication and rollback |
| [0017](0017-gcp-cloud-run-gcs-and-prometheus-sidecar.md) | Accepted for local implementation | Dual-provider GCS/S3 file storage, separated Cloud Run identities, and loopback Managed Prometheus sidecar |
| [0018](0018-private-android-downloads.md) | Accepted | Private Android test releases |
| [0019](0019-android-push.md) | Accepted | Push-triggered private Android builds |
| [0020](0020-patient-and-doctor-localization.md) | Accepted for local implementation | Patient and doctor localization in English and five Indian languages |
| [0021](0021-cloud-run-memorystore.md) | Accepted | Direct VPC egress and a Redis startup check on Cloud Run |
| [0022](0022-cloud-run-flutter-web.md) | Accepted | Independent Flutter web builds for Cloud Run and Vercel |
| [0023](0023-firestore-demo.md) | Accepted | Fresh GCP demo on Firestore Enterprise with sparse uniqueness |

Future architecture changes should add a new decision or explicitly supersede an existing record. Historical accepted records should not be rewritten to imply a decision was never made.
