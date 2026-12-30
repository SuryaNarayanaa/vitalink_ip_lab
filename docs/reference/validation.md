# Documentation validation report

## Firestore live Cloud Run cutover, 2026-12-30

Cloud Build `85ca53d1-d879-4c01-a1ea-67bb14dd5e01` (commit `2be3503`) deployed `vitalink-api-00005-7jf` at 100% traffic with `vitalink-MONGO_URI` v2 (Firestore Enterprise), `vitalink-REDIS_URL` v2 (Memorystore), `vitalink-CORS_ALLOWED_ORIGINS` v3, `vitalink-runtime` SA, `api` + `collector` containers, and Direct VPC egress (`default`/`default`, `private-ranges-only`). Startup logs confirmed `redis.startup_ping_passed`, `firestore.indexes_verified`, connection to `ea5ffc41-7c00-4a96-b8bf-6db9f70020b7.eur3.firestore.goog`, `/health/ready` startup probe success, and `run-gmp-sidecar` 1.2.0 ready (with a non-fatal BullMQ `volatile-lru` vs `noeviction` warning on Memorystore).

Live probes passed: public `GET /health/ready` returned HTTP 200 (`database.connected=true`, `notification_worker.started=true`, `configuration.ready=true`); `python scripts/gcp/verify_web.py` passed all 10 HTTP checks on both Cloud Run web origins; `node scripts/gcp/firestore-smoke.cjs <local-demo-file> --live` passed all 17 authenticated `DEMODOCTOR` and `DEMOPATIENT` API requests (login, profile, roster, patient home, token refresh, stale-token 401, logout, post-logout 401); and `https://vitalinkwebapp.vercel.app/api/v1` returned HTTP 200. Documentation validation (`validate_docs.py`), strict MkDocs (`mkdocs build --strict`), and `git diff --check` passed. No OpenAPI, schema, Mermaid, or Structurizr inputs changed. See the [rollout log](../operations/gcp-setup-and-troubleshooting-log.md#phase-10-fresh-gcp-demo-database-2026-12-30).

## Firestore demo preparation, 2026-12-30

The 71-index verification, synthetic uniqueness races, transaction seed, runtime OIDC job and local doctor/patient API rehearsal passed. The Docker recovery test initially lacked a running engine. After starting Docker Desktop all seven recovery cases passed. The TypeScript build and six Jest suites passed (71 tests across authentication, admin TOTP recovery and bootstrap, Firestore isolation, Redis startup and scheduling). Documentation validation and strict MkDocs passed. OpenAPI lint accepted the unchanged contract with 108 existing warnings. All 29 Mermaid diagrams rendered. Structurizr inputs were unchanged. See the [rollout log](../operations/gcp-setup-and-troubleshooting-log.md#phase-10-fresh-gcp-demo-database-2026-12-30).


## Final Cloud Run release, 2026-12-30

All three Cloud Builds succeeded. `deploy/gcp/verify.sh` passed on the serving API. `python scripts/gcp/verify_web.py` passed for each web origin, 10 HTTP checks per origin. Vercel served a bundle referencing Render and returned JSON from its API index. HTTP checks did not use patient data or sign in to the application. See [verified revisions](../operations/gcp-setup-and-troubleshooting-log.md#phase-9-cors-release-and-public-invocation-2026-12-30).

## Firestore pilot, 2026-12-30

Mongoose connected to the isolated Firestore database. A synthetic write, lookup and abort passed. All three partial-index examples failed with code 2. A separate metadata check confirmed removal of the temporary collection. See [test details](gcp-database-storage-research.md#live-firestore-compatibility-test-2026-12-30). The API database pin and model inventory did not change.

## Cloud Run web build, 2026-12-30

Private Cloud Run web root, bootstrap and bundle checks passed. CORS v3 matched the expected six entries. Local Flutter 3.44.4 compiled a release with the Cloud Run API origin and /api/v1. The cloud recipe uses the CI version 3.44.8. YAML parsing and Bash syntax checks passed. Live release evidence appears in the [rollout log](../operations/gcp-setup-and-troubleshooting-log.md).

## Memorystore release, 2026-12-30

The TypeScript build and both Jest suites (`redis-startup.unit`, `schedulers.unit`) passed, 8 tests total. Bash syntax checks passed for release and verification. Documentation validation, strict MkDocs, whitespace checks and all 29 Mermaid renders passed. OpenAPI lint accepted the unchanged contract with 108 existing warnings. No Structurizr input changed.

Before rollout, authenticated live and ready probes returned 200 and metrics returned 404 on the old revision. Secret Manager reported both Redis versions enabled. See the [GCP log](../operations/gcp-setup-and-troubleshooting-log.md) for live evidence.
## GCP setup and troubleshooting log, 2026-12-30

Added [`docs/operations/gcp-setup-and-troubleshooting-log.md`](../operations/gcp-setup-and-troubleshooting-log.md), registered it in `mkdocs.yml`, and updated [`docs/reference/open-questions.md`](open-questions.md#gcp-cloud-run-gcs-and-managed-prometheus-rollout-verification-2026-12-12) to capture the complete GCP rollout history (2026-12-12 through 2026-12-30), live resource inventory, and all 8 setup/CI/CD/VPC errors and resolutions across both GCP threads.

- `python scripts/docs/validate_docs.py` passed (local links, API operations, model markers, OpenAPI parity, workflow YAML).
- `mkdocs build --strict` passed.
- `git diff --check` passed. No OpenAPI, schema, Mermaid, or Structurizr inputs changed.

## Patient and doctor P0/P1 UX workflows, 2026-12-20

Implemented all six P0 and P1 UX improvements across the backend and Flutter portals:

- **P0 — Explicit report review confirmation and notification wording:** `ReportReviewSheet` replaces the ambiguous switch + single save button with explicit `Save and mark reviewed`, `Save notes only` (disabled when notes are unchanged), and `Cancel` actions; `DoctorReportsPage` only submits changed fields and reports pending status accurately (`"Notes saved. Report still awaits review."`); `PUT /doctors/patients/{op_num}/reports/{report_id}` skips DB writes, audits, and patient notifications on unchanged no-op requests, attaches `report_id` and `review_outcome` metadata to in-app notifications, and `buildSafePushPayload` distinguishes `"Doctor Note Added"` from `"Report Reviewed"` while keeping FCM `data` restricted to `notification_id`.
- **P0 — Attention-independent doctor patient search:** Doctor roster search covers all assigned patients regardless of the `Needs attention` filter, indicates when searching across all patients, restores the previous filter when cleared, and omits the redundant filter button beside the search bar while the top filter control is visible.
- **P1 — Patient Home daily dosage recording & Dosage Management hierarchy:** `GET /patient/profile?view=home` returns server-calculated `today_dose` (computed via a single-day `$filter` on `taken_doses` while still omitting `taken_doses` arrays and `doctor_updates`) plus `inr_history.review_status`; `PatientPage` renders the shared `TodayDoseCard` at the top with date/amount confirmation and persistent `Recorded today` status, replaces repetitive unread-count dialogs with an inline contextual doctor-update banner (preserving `SYSTEM_ANNOUNCEMENT` dialogs), and adds a direct `Update INR` shortcut; `PatientTakeDosagePage` places `Today's dose` above `Doses not recorded` and moves `View Dosage Calendar` below.
- **P1 — Direct report review and scannable metrics on doctor cards/table:** `DoctorPatientCards` and `DoctorPatientTable` display scannable INR/target, pending-count/waiting-age, next-review, and recording-gap pills alongside a direct one-tap `Review report` action that opens that patient's Reports view immediately.
- **P1 — Authenticated notification and push deep-linking:** `NotificationDestination` maps patient and doctor notifications (`DOSAGE_REMINDER`, `INR_REMINDER`, `REPORT_UPDATED` with `report_id`, `DOSAGE_UPDATED`, `NEXT_REVIEW_UPDATED`, `INSTRUCTIONS_UPDATED`, `DOCTOR_REASSIGNED`, `APPOINTMENT_REMINDER`, `REPORT_AVAILABLE`, `PATIENT_REASSIGNED`, `CRITICAL_ALERT`) to their direct portal destinations across `NotificationCenterPage`, Home contextual banners, and `PushNotificationService` (resolving opaque `notification_id` payloads only after active-session and password-policy verification, with cold-start handoff through `SessionBootstrapPage`).
- **P1 — Streamlined INR entry and direct-calendar review scheduling:** `PatientUpdateINRPage` auto-focuses the INR field when opened directly, marks today's editable date with a `Today` badge, labels attachment as `Attach report (optional)`, supports keyboard `Done` submission, displays a server-confirmed inline `Awaiting doctor review` banner and per-report review pills, and auto-expands highlighted reports; `ViewPatientPage` embeds an inline `CalendarDatePicker` showing the current review date (`Change date` -> choose day -> `Save date`) while preserving pending spinner and retry behavior.

Verification results:

- **Backend build & unit suites:** `npm.cmd run build` (`tsc && tsc-alias`) passed; 4 non-container Jest suites (`ux-review-and-home.unit.test.ts`, `pushpayload.test.ts`, `schedulers.unit.test.ts`, `doctor-attention.test.ts` — 21/21 tests) passed. Docker Desktop and a local MongoDB instance were unavailable during this run, so Testcontainers-backed `doctorcontroller.test.ts` and `patientcontroller.test.ts` remain pending container-backed execution (tracked in [open questions](open-questions.md#ux-p0p1-workflow-verification-2026-12-20)).
- **Localization & property sync:** Updated all 6 ARB catalogs (`en`, `hi`, `kn`, `ml`, `ta`, `te`), `app_properties.json`, `app-properties.defaults.json`, `property_defaults.dart`, `property_lookup.dart`, `localized-copy.json`, and generated localizations; `python scripts/properties/sync.py --check` (893 properties), `python scripts/properties/locales.py --check` (749 messages across 6 locales), and `flutter gen-l10n` all passed.
- **Flutter analysis & tests:** Full `flutter analyze --no-pub` passed with zero issues; full `flutter test --no-pub` passed all 287 tests, including new end-to-end coverage in `frontend/test/features/ux_p0_p1_workflows_test.dart`, updated `report_review_sheet_test.dart`, `review_update_feedback_test.dart`, `portal_interactions_test.dart`, and `patient_home_data_test.dart`.
- **Documentation & OpenAPI checks:** `python scripts/docs/validate_docs.py` (140 local links, 124/124 API operations, 20/20 models, identical `docs/api/openapi.yaml` and `backend/docs/api/openapi.yaml`), `mkdocs build --strict`, `npm.cmd run lint:openapi --prefix backend` (valid description, 108 pre-existing warnings), and `git diff --check` passed. Mermaid diagrams and Structurizr workspace inputs did not change. Physical-device FCM tap delivery and soft-keyboard ergonomics remain unverified from this workstation; see [open questions](open-questions.md#ux-p0p1-workflow-verification-2026-12-20).

## Portal read, auth & compression performance — Pass 3, 2026-12-20

Extended Pass 2's two-read architecture across login, token refresh, admin RBAC middleware, doctor detail/reports/profile, full patient profile, update summary, `/auth/me`, and global admin dashboard stats, and added zero-dependency gzip compression (`backend/src/middlewares/compression.middleware.ts`) for non-`/auth/` JSON `GET` responses ≥ 1 KB (skipping SSE streams and strong-`ETag` responses while preserving `Cache-Control: no-store`).

Ran a paired authenticated comparison (`Pass 2` at `96dadcf` vs `Pass 3`) against the configured MongoDB Atlas database (Atlas ping `42.4 ms` → `41.8 ms`), alternating build order across 2 warm-ups and 15 timed rounds for all 8 GET workflows (240 timed GET requests), 3 paired login rounds per account (`PAT001` & `DOC001`), and 2 paired token-refresh rounds.

| Workflow | Pass 2 avg (reads) | Pass 3 avg (reads) | Latency delta | Wire size (Pass 2 → Pass 3) | Data matches |
| --- | ---: | ---: | ---: | ---: | ---: |
| Doctor login (`POST /auth/login`) | 921.5 ms (12) | 440.3 ms (5) | 52.2% faster | uncompressed (`/auth/*`) | 3/3 |
| Patient login (`POST /auth/login`) | 820.7 ms (12) | 442.5 ms (5) | 46.1% faster | uncompressed (`/auth/*`) | 3/3 |
| Token refresh (`POST /auth/refresh`) | 221.4 ms (4) | 136.4 ms (2) | 38.4% faster | uncompressed (`/auth/*`) | 2/2 |
| Full patient profile (`GET /patient/profile`) | 254.2 ms (7) | 92.7 ms (2) | 63.5% faster | 8,547 B → 2,535 B (−70.3%) | 15/15 |
| Doctor profile (`GET /doctors/profile`) | 212.6 ms (5) | 97.6 ms (2) | 54.1% faster | 809 B (< 1 KB) | 15/15 |
| Doctor reports (`GET /doctors/patients/{op}/reports`) | 130.2 ms (3) | 89.4 ms (2) | 31.3% faster | 6,347 B → 1,478 B (−76.7%) | 15/15 |
| Doctor patient detail (`GET /doctors/patients/{op}`) | 132.2 ms (3) | 92.9 ms (2) | 29.7% faster | 12,719 B → 2,780 B (−78.1%) | 15/15 |
| Session identity (`GET /auth/me`) | 129.2 ms (3) | 87.9 ms (2) | 31.9% faster | uncompressed (`/auth/*`) | 15/15 |
| Doctor roster (`GET /doctors/patients`, 54 pts) | 136.4 ms (2) | 128.1 ms (2) | 6.1% faster | 39,080 B → 4,515 B (−88.4%) | 15/15 |
| Dosage calendar (`GET /patient/dosage-calendar`) | 91.9 ms (2) | 90.3 ms (2) | 1.7% faster | 23,812 B → 2,096 B (−91.2%) | 15/15 |
| Doctor updates summary (`GET /patient/doctor-updates/summary`) | 87.0 ms (3) | 87.5 ms (2) | −1 DB read | 421 B (< 1 KB) | 15/15 |

All 120 paired GET comparisons matched identically (ignoring 3 legacy unpersisted `health_logs._id` values on `PAT001`). Zero clinical collections were written; all benchmark sessions were logged out and verified revoked.

- Backend TypeScript build (`npm.cmd run build`) and 22 backend Jest suites (`compression.middleware`, `systemconfig-runtime`, `doctor-attention`, `admin-role-policy-unit`, `admin-role-policy-integration`, `patientcontroller`, `doctorcontroller`, `authcontroller`, `admin-critical-regressions`, `workstream-a-hardening`, `admincontroller`, `statisticscontroller`, `statistics-access-wave2`, `phoneverification`, `devicetoken`, `schedulers.unit`, `admin-access-unit`, `admin-lifecycle-enforcement`, `admin-protected-surfaces-wave2`, `admin-rbac-v2-route-enforcement`, `admin-totp-bootstrap-unit`, `admin-totp-recovery` — 496/496 tests) passed completely against the isolated MongoDB replica set.
- Documentation checks passed: `python scripts/docs/validate_docs.py` (131 local links, 123/123 API operations, 20/20 models, identical OpenAPI copies), `mkdocs build --strict`, and `git diff --check`.
- Hosted server deployment latency and physical-device rendering remain unverified; see [deployment and device verification](open-questions.md#portal-latency-2026-12-20).

## Role-specific animated vector onboarding redesign, 2026-12-20

Redesigned first-run onboarding (`frontend/lib/features/onboarding/onboarding_page.dart`, `models/onboarding_models.dart`, `widgets/onboarding_controls.dart`, `widgets/patient_onboarding_scenes.dart`, `widgets/doctor_onboarding_scenes.dart`, and seven hand-authored `viewBox`-only clinical SVGs in `frontend/assets/onboarding/*.svg`) with distinct interactive three-step experiences for patients and doctors on the shared `ProfilePalette` slate/indigo surface, removing runtime `GoogleFonts` network fetches and replacing flat raster artwork with bounded staggered vector stroke draw-on and motion-along-path previews using synthetic local data.

- Localized all 15 onboarding strings across all 6 ARB catalogs (`en`, `ta`, `hi`, `kn`, `ml`, `te`), synchronized `app_properties.json`, `property_defaults.dart`, `app-properties.defaults.json`, `property-inventory.json`, and `property_lookup.dart` (`python scripts/properties/sync.py`, `python scripts/properties/locales.py --check`, `flutter gen-l10n`).
- Static analysis (`flutter analyze --no-pub lib/features/onboarding/ test/features/onboarding/ test/features/login/login_and_onboarding_fixes_test.dart`) passed with zero issues.
- Widget test suites (`test/features/login/login_and_onboarding_fixes_test.dart` and `test/features/onboarding/onboarding_redesign_test.dart`, 12/12 tests) passed, covering patient and doctor interactive scenes, route-argument and persisted-session role hydration, double-tap completion guarding, reduced-motion (`disableAnimations: true`) without `AnimatedSize` layout mutation, compact landscape (`640x360`), narrow portrait (`320x568`) at `1.3x` text scale, and live Tamil (`ta`) locale switching.
- Rendered local PNG frames across mid-draw and settled states for all patient and doctor slides to verify stroke draw-on fidelity, contrast, and zero clipping; physical-device gesture/haptic acceptance remains unverified from this workstation.
- Documentation checks (`mkdocs build --strict`, `python scripts/docs/validate_docs.py`, and scoped `git diff --check`) ran; no API, schema, Mermaid, or Structurizr inputs changed.

## Portal read performance — Pass 2 round-trip fusion, 2026-12-20

Reduced every authenticated portal read to two MongoDB read commands (one live `User` aggregation fusing `SystemConfig`, `AuthSession`, role profile, and active `Hospital` with zero cross-request caching, plus one endpoint query/aggregation). `getPatientHome` joins patient account and assigned doctor metadata server-side; `getPatients` reuses the request-scoped `hospital_id` and joins active patient accounts server-side; `enforceSystemFeatureFlags` skips `maintenance_mode` lookups on control-plane routes and fuses live `SystemConfig` reads with `authenticate` on non-control-plane Bearer requests.

Ran a 3-way authenticated comparison (`baseperf` original at `42557b6` vs Pass 1 vs Pass 2) against the configured MongoDB Atlas database (`54` active roster patients for `DOC001`, `20` INR entries for `PAT001`), cycling build order across 2 warm-ups and 20 timed rounds per workflow (240 timed authenticated HTTP requests; initial Atlas ping `113.9 ms`, final ping `34.0 ms`).

| Workflow | Original avg (reads) | Pass 1 avg (reads) | Pass 2 avg (reads) | Pass 2 median | Pass 2 vs Pass 1 | Pass 2 vs Original |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Doctor roster (`GET /doctors/patients`) | 525.2 ms (8) | 475.9 ms (8) | 180.1 ms (2) | 174.9 ms | 62.2% faster | 65.7% faster |
| Patient home (`GET /patient/profile?view=home`) | 555.3 ms (17) | 427.2 ms (9) | 123.1 ms (2) | 92.9 ms | 71.2% faster | 77.8% faster |
| Dosage calendar (`GET /patient/dosage-calendar`) | 329.7 ms (6) | 256.9 ms (6) | 121.8 ms (2) | 108.7 ms | 52.6% faster | 63.1% faster |
| Missed doses (`GET /patient/missed-doses`) | 313.2 ms (6) | 253.0 ms (6) | 115.8 ms (2) | 106.1 ms | 54.2% faster | 63.0% faster |
| **Overall average** | **430.8 ms (9.3)** | **353.2 ms (7.3)** | **135.2 ms (2.0)** | **120.7 ms** | **61.7% faster** | **68.6% faster** |

Pass 2 was faster in 80 of 80 paired comparisons against both Original and Pass 1, and matched comparable clinical data in 80 of 80 pairs (ignoring 3 legacy unpersisted `health_logs._id` values on `PAT001`). Zero clinical collections were written; only normal login/logout/session telemetry writes occurred, and both benchmark sessions were logged out and verified revoked.

- Backend TypeScript build (`npm.cmd run build`), OpenAPI lint (`npm.cmd run lint:openapi`, valid with 107 pre-existing warnings), and 7 backend Jest suites against the isolated local MongoDB replica set (`systemconfig-runtime`, `doctor-attention`, `patientcontroller`, `doctorcontroller`, `authcontroller`, `admin-critical-regressions`, `workstream-a-hardening`) passed completely; Flutter analysis (`flutter analyze --no-pub`) reported zero issues and patient home/portal tests passed (9/9).
- Documentation checks passed: `python scripts/docs/validate_docs.py` (130 local links, 123/123 API operations, 20/20 models, identical OpenAPI copies), `mkdocs build --strict`, and `git diff --check`.
- Hosted server deployment latency and physical-device rendering remain unverified; see [deployment and device verification](open-questions.md#portal-latency-2026-12-20).

## Portal read performance, 2026-12-20

Compared the compiled backend at 42557b6 with the optimized routes using authenticated loopback HTTP and the same isolated single-node MongoDB replica set. The fixture had 300 assigned active patients, each with 100 unsorted INR entries and 900 recorded doses. Each workflow ran four warm-ups and 20 timed loads per build. Patient home measures the two original concurrent profile and report reads versus one home profile request. Both cases exclude shell notifications and rendering.

| Workflow | Median before | Median after | p95 before | p95 after |
| --- | ---: | ---: | ---: | ---: |
| Doctor roster | 1112.6 ms | 287.7 ms | 1249.1 ms | 358.5 ms |
| Patient home data | 65.8 ms | 31.5 ms | 80.4 ms | 41.0 ms |
| Dosage calendar | 34.4 ms | 25.7 ms | 38.3 ms | 29.9 ms |
| Missed doses | 26.1 ms | 15.4 ms | 28.5 ms | 19.9 ms |

Home response bodies totaled 124,033 bytes before and 31,260 after. MongoDB read commands fell from 17 to 9. All returned home fields matched the original profile, and all 100 chart entries matched the corresponding report fields. Calendar and missed-dose responses matched exactly. All 300 roster rows matched in order and content after excluding the per-request `calculated_at` timestamp.

The backend TypeScript build passed. All 233 tests across the patient, doctor, authentication and attention suites passed. Docker was unavailable, so a local Jest adapter pointed the container setup at the already initialized native replica set. The database and HTTP handlers were real. All 271 Flutter tests in the run passed and Flutter analysis reported no issues. Documentation validation, strict MkDocs, OpenAPI parity and scoped whitespace checks passed. OpenAPI lint accepted the contract with 107 warnings. Mermaid and Structurizr inputs were unchanged.

Host load varied. An earlier run measured roster medians of 775.2 and 285.0 ms, and home medians of 49.3 and 33.0 ms. These samples establish local improvements only. See [deployment and device verification](open-questions.md#portal-latency-2026-12-20).

## Profile redesign & event-specific push notifications, 2026-12-20

Redesigned both Patient and Doctor profile screens and edit modals (`frontend/lib/core/widgets/common/profile_surface.dart`, `frontend/lib/core/widgets/patient/patient_profile_widgets.dart`, `frontend/lib/features/patient/patient_profile_page.dart`, `frontend/lib/core/widgets/doctor/doctor_profile_widgets.dart`, `frontend/lib/features/doctor/doctor_profile_page.dart`) onto a cohesive neutral slate surface (`#F5F6FA`) paired with a single clinical indigo accent family (`#1E1B4B` monogram ink and `#4F46E5` / `#EEF2FF` accents aligned with the portal bottom-navigation chrome) and a three-tier focal hierarchy (`ProfileFocalCard` with a `#F8F9FC` inset clinical/roster metric well, elevated secondary detail cards, and quieter `#FAFAFC` account cards), eliminating clashing gradients/neon-orange accents, duplicate clinician fields, and buried clinical updates, and adding `Change password` access to the doctor profile.

Replaced the single generic outbound FCM push body with `buildSafePushPayload` in `backend/src/services/notification-delivery.service.ts`, mapping each `NotificationType`, `DoctorChangeType`, and recipient role to an event-specific, PHI-free lock-screen prompt while keeping `data` restricted to `notification_id`.

- Backend TypeScript build (`npm.cmd run build`) and unit tests (`npx.cmd jest --runInBand tests/pushpayload.test.ts`, 4/4 tests covering all notification types, doctor change types, role-scoped missed-dose alerts, and generic fallback) passed.
- Targeted Flutter static analysis (`flutter analyze --no-pub lib/ ...`) passed with zero diagnostics; 23/23 profile and interaction Flutter tests passed (`patient_profile_widgets_test.dart`, `doctor_portal_widgets_test.dart`, `patient_portal_fixes_test.dart`, `portal_interactions_test.dart`).
- Side-by-side before/after profile comparison captured in `deliverables/VitaLink-profile-comparison.png` using synthetic patient/clinician records.
- Documentation validation (`python scripts/docs/validate_docs.py`), strict MkDocs build (`mkdocs build --strict`), and `git diff --check` passed. Physical-device FCM lock-screen delivery remains unverified from this workstation.

## Portal interactions polish, 2026-12-19

Implemented and refined ten portal interactions across the patient and doctor Flutter surfaces: interactive INR chart with continuous finger-tracking scrub overlay, magnetic reticle, floating callout, therapeutic status HUD and test-details sheet (`InrHistoryTrend`), scroll-interpolated frosted search and attention-filter header (`DoctorDashboardPage`), queue-aware continuous report review banner with explicit `Next pending` action (`DoctorReportsPage`), swipeable dosage calendar with stationary weekday headers, dynamic row height, directional month transitions and fluid adherence bar (`DoseHistoryCard`), in-place expanding previous report cards (`PatientUpdateINRPage`), shared sliding-pill floating bottom navigation (`PortalBottomNav`, `PatientBottomNavBar`, `DoctorBottomNavBar`) with per-tab scroll isolation and return-to-top (`PortalTabs`), unified attachment card with PDF/image preview, smoothly interpolated `onSendProgress` progress bar and draft-preserving inline retry (`PatientUpdateINRPage`, `PatientRepository`, `ApiClient`), zero-blink morphing odometer notification badge (`MotionBadge`), dual Avatar+Name `Hero` morph into an optimistic detail header card (`DoctorDashboardPage`, `ViewPatientPage`), and keyboard-aware compact forms with shadowed sticky footers (`PatientUpdateINRPage`, `ReportReviewSheet`).

- All 267 Flutter tests passed (`flutter test --no-pub`), including nine regression tests in `frontend/test/core/portal_interactions_test.dart` and updated month-navigation assertions in `frontend/test/features/doctor/dose_history_card_test.dart`.
- Full `flutter analyze --no-pub` passed with zero diagnostics.
- Side-by-side before-and-after video comparison (`deliverables/VitaLink-interactions-comparison.mp4`) was captured across all nine scenes using synthetic patient/report records and simulated network latency/failure, and audited frame by frame for typography, alignment, and keyboard-inset fidelity.
- Documentation validation (`python scripts/docs/validate_docs.py`), strict MkDocs build (`mkdocs build --strict`), and `git diff --check` passed; no API, schema, Mermaid, or Structurizr inputs changed. Physical-device haptic and soft-keyboard acceptance remain pending.

## Android push trigger, 2026-12-19

The private workflow now listens for source marker pushes and manual dispatch. Validation covers workflow YAML, documentation parity, strict MkDocs and Mermaid rendering. End-to-end verification requires the main push and corresponding private Actions run.


## Private Android downloads, 2026-12-19

Verified build 153 from GitHub Actions run 50506881472 with Android apksigner. The signing certificate matches the local release keystore. The private release asset digest matches the original APK and an anonymous request to the stable URL returned 404. Documentation validation, strict MkDocs and rendering all 29 Mermaid diagrams passed. No API or Structurizr inputs changed. See [device verification](open-questions.md#android-test-downloads-2026-12-19).


## Portal header and app icon, 2026-12-19

Both Flutter tests in `test/core/portal_header_test.dart` passed for partial collapse, a 350 ms pause during a drag, a 7 logical pixel reversal, settling, returning on upward scroll, horizontal scrolling and tab changes. Targeted Dart analysis passed. The comparison uses the patient scaffold with sample reports and a local font. The launcher generator completed for Android, iOS and web. Physical device installation was not tested.

## GCP Cloud Run, GCS storage, and Managed Prometheus sidecar, 2026-12-12

Added dual-provider Google Cloud Storage support (`backend/src/config/gcs-client.ts`, `backend/src/config/storage-provider.ts`, `FileAssetStorageProvider.GCS`, and `GCS_BUCKET` validation/readiness), loopback-only Prometheus HTTP metrics (`backend/src/utils/metrics.ts`, `METRICS_ENABLED`, `127.0.0.1:8080/metrics`, status-class-only histogram), and checked-in Cloud Run/IAM/Cloud Build/Grafana scripts under `deploy/gcp/`, alongside [ADR-0017](../decisions/0017-gcp-cloud-run-gcs-and-prometheus-sidecar.md) and updated deployment, security, entity, environment, and monitoring documentation.

| Check | Result | Evidence |
| --- | --- | --- |
| Backend TypeScript build | Pass | `npm.cmd run build` (`tsc && tsc-alias`) in `backend/` |
| Focused GCS, purge, backfill, config, and metrics suites | Pass | 6 suites, 60 tests (`gcp.test`, `fileupload.test`, `patientfilepurge.test`, `backfillfileassets.test`, `fileassetconfig.test`, `malwarescan.test`), re-verified after allowing explicit `MALWARE_SCAN_ENABLED=false` opt-out in production readiness and updating `deploy/gcp/release.sh` / `secrets.txt` |
| All non-container backend suites | Pass | 33 suites, 259 tests with `npx.cmd jest --runInBand --runTestsByPath` |
| GCP script & config validation | Pass | `bash -n` on all 5 `deploy/gcp/*.sh` scripts (re-verified on 2026-12-24 after switching defaults back to `vitalink-build`, `vitalink-runtime`, and `USE_SECRET_MANAGER=true` following owner setup); LF-only check on scripts and `secrets.txt`; JSON/YAML parse of `grafana.json` and `cloudbuild.yaml`; synthetic pass/fail/null-field tests on `deploy/gcp/check_bucket.py` |
| Production dependency audit | Existing upstream advisories | `npm.cmd audit --omit=dev --audit-level=high` reported pre-existing advisories in `mongodb`/`mongoose`, `websocket-driver` (`firebase-admin`), and `cross-spawn`; neither `@google-cloud/storage` nor `prom-client` added high/critical advisories |
| Documentation contract | Pass | `python scripts/docs/validate_docs.py`: 121 local links, 122 matching API operations, 20 matching models, identical OpenAPI copies, 6 workflow YAML files |
| Strict MkDocs build | Pass | `mkdocs build --strict` succeeded |
| OpenAPI lint | Pass with warnings | `npm.cmd run lint:openapi --prefix backend`: valid description, 106 pre-existing warnings |
| Mermaid | Pass | Extracted and rendered all 29 diagrams with `@mermaid-js/mermaid-cli` |
| Structurizr | Not rerun | `docs/architecture/workspace.dsl` was not modified in this change (Docker daemon unavailable) |
| Whitespace integrity | Pass | `git diff --check` |
| Docker build & container-backed tests | Unverified | Docker Desktop's Linux engine was stopped during this run, so `docker build -t vitalink-gcp:check backend` and Testcontainers MongoDB/Redis suites remain unverified |
| Live GCP execution & observability | Unverified | No live GCP resources, secrets, triggers, Cloud Run revisions, or Grafana dashboards were deployed from this workstation; see [open questions](open-questions.md#gcp-cloud-run-gcs-and-managed-prometheus-rollout-verification-2026-12-12) |

## Report date semantics, 2026-11-15

Inspected the shared PremiumReportCard, its doctor/patient consumers and the report date mapping. The removed Recorded at subtitle formatted test_date as a time, which invented midnight for date-only values. Cards now retain the test date and omit the recording-time claim for every report. No recorded timestamp is inferred from test_date, and stored dates are unchanged.

Three widget regressions passed for a date-only string, UTC midnight and a non-midnight timestamp. Each retains the formatted test date and omits Recorded at. Documentation validation and strict MkDocs build passed. No API, persistence, Mermaid or Structurizr inputs changed. Hosted visual acceptance remains unverified.

## Review-date saving feedback, 2026-11-15

Inspected the patient-detail review-date dialog and repository write path. The Update button previously remained unchanged while awaiting the API. It now immediately shows an Updating spinner and disables submission, date selection and dismissal while saving. Success uses the page's captured messenger for confirmation and refreshes detail data. Failure preserves the selected date and presents an inline error with retry enabled.

Two controlled-future widget regressions passed for delayed success and failure followed by retry. They verify pending feedback, disabled controls, request counts, confirmation and detail refresh. Targeted Dart analysis, documentation validation and strict MkDocs build passed; the UI detector reported no findings. No API, schema, Mermaid or Structurizr inputs changed. This slice was verified through widget tests; live hosted interaction and visual acceptance remain unverified.

## Parallel local QA repairs, 2026-11-14

Three delegated implementation groups repaired the patient dosage, patient presentation/report forms, and doctor/admin findings; integration work repaired route restoration, login labels and web cache startup. The existing APIs and persistence models are unchanged. All 218 Flutter tests passed (198 existing plus 20 new), including server-dated dose recording/state refresh, immediate INR history invalidation, profile age bounds, target-relative context, chart spacing, history row serialization, administrator scope gating and login/route checks. Full Dart analysis passed with no diagnostics. The production web build, documentation validator, strict MkDocs build and whitespace checks passed. The mechanical UI detector returned no findings.

Local production-browser checks passed for target context, recording today and observing taken-state refresh, calendar notification access, calendar reload restoration, immediate INR history visibility without a tab redirect, and absence of the native cache initialization error. Evidence is recorded under the ignored local output/qa-fixes-2026-11-14 artifacts. Widget tests do not by themselves establish deep-link behavior: the first browser reload exposed the platform route-name mismatch, and startup was changed to capture the browser fragment before Navigator initializes. Hosted deployment, full physical-device/screen-reader checks and live external integrations remain unverified. No OpenAPI, Mermaid, Structurizr or model inputs changed in this repair.

## Restored cards and responsive doctor table, 2026-11-13

The table's intrinsic width left most of a large viewport unused. Restored the Cards/Table choice with Cards as the default, one-to-four responsive columns, shared selection and explicit View details actions. The table now has a minimum width equal to its viewport and wider name cells on desktop. View switching preserves filters, search and selection; both views enable the existing selected-patient Reports flow.

Eleven doctor tests passed, including four-reason containment, missing-OP restrictions, card selection at 390/768/1440/1920, cross-view selection and report context, and full-width table sizing. All 198 Flutter tests passed after both follow-up fixes. Targeted Dart analysis, release preview build, documentation validation, strict MkDocs build and whitespace checks passed. UI detector returned no findings. Local browser checks captured phone/tablet/desktop cards and the wide table and opened the selected card's reports. Evidence is under `build/verification/doctor-cards-*.png`, `doctor-table-wide.png` and `doctor-card-reports-phone.png`. The mentor PDF is updated with seven comparison pages. No API, persistence, Mermaid or Structurizr inputs changed; hosted authenticated acceptance remains pending.

## Patient calendar return navigation, 2026-11-13

Inspected the patient scaffold, shell routes, dosage page and shared calendar before changing them. The standalone calendar omitted the dosage gradient and any visible return control. It now shares the dosage background and exposes a labeled back arrow outside query loading/error content. Back and the bottom Dosage tab pop to the previous dosage page, with a dosage-route replacement when no prior page exists.

Eight patient workflow tests passed, including round-trip back and bottom-tab navigation at 390/768/1440 widths, direct entry, recent-only doses and historical month navigation. Targeted Dart analysis, the release verification build, documentation validator and strict MkDocs build passed. UI detector reported no findings. Local browser captures use synthetic records: `build/verification/calendar-back-phone.png` and `calendar-back-desktop.png`. Browser back-arrow navigation returned to the recent-dose screen. Hosted acceptance remains unverified. No API, model, Mermaid or Structurizr inputs changed.

## Patient INR chart periods, 2026-11-13

Inspected the patient dashboard chart and report-bundle date mapping. The previous chart plotted every result by array index and labeled only the day number. The new component defaults to this calendar month and offers last-six/last-twelve calendar-month windows, ending today. It displays exact dates and result count, sorts valid readings by test date, uses elapsed-day X positions and straight line segments, and shows full dates in tooltips. It filters already loaded history without new requests or clinical aggregation. Empty months stay empty; future/invalid values are excluded.

- Six focused Flutter cases passed: default-month filtering, chronological order and real day spacing; six/twelve-month boundaries and dropdown selection at phone/tablet/desktop widths; empty months; and a single result on month day one. The complete Flutter suite passed all 190 tests.
- Focused Dart analysis passed without diagnostics. Release preview build, documentation validation, strict MkDocs build, 891-property catalogue validation and whitespace checks passed. UI detector returned no findings.
- Browser evidence uses the production chart component with synthetic dated results and a fixed 13 November 2026 clock. Monthly and six-month phone screenshots and a yearly desktop screenshot are saved under build/verification/inr-trend-*.png. The shared preview stopped producing frames on resize; headless Edge captured the yearly view. Hosted deployment and real-account acceptance remain unverified. No additional API, schema, Mermaid or Structurizr inputs changed in this slice; OpenAPI parity remains covered by documentation validation.


## Adjacent patient-detail preloading, 2026-11-13

Inspected ViewPatientPage, DoctorRepository, doctor query keys, invalidation paths, and the installed flutter_tanstack_query implementation before changing the fetch lifecycle. Creating an existing QueryClient query starts its fetch; foreground access reuses that instance. The lazy PageView now prepares adjacent layouts and warms only the immediate previous/next detail queries using the established session-scoped key. Existing details remain visible during a refresh with progress/error feedback. Long action labels can wrap within narrow buttons. Reports and attachments are not prefetched.

- Hosted baseline: two uncached Next transitions took 3605 ms and 3297 ms in the existing signed-in deployment. Timing ended when the next patient's identity appeared in the accessibility tree.
- Local release fixture: each synthetic detail fetch deliberately waits 3000 ms. After preload completes, Next makes the next identity fully visible in 468 ms at 390 px, 609 ms at 768 px, and 339 ms at 1440 px, including page movement. These are different environments/datasets and do not establish a production speedup or p95. Each patient was requested once; no browser page errors were reported.
- Three new widget regressions passed: only adjacent queries start, warm Next completes within the 350 ms virtual-time animation check, rapid Next reuses the pending request, and invalidation loads updated details. The complete Flutter suite passed all 184 tests. Tests use the Flutter SDK Roboto font for phone layout checks.
- Focused Dart analysis and the release verification build passed. Documentation validation, strict MkDocs build, property catalogue validation and whitespace checks passed. No additional API, persistence, Mermaid or Structurizr changes were made in this slice; API copies remain identical. OpenAPI lint was already successful for this combined change with 106 existing warnings. UI detector returned no findings.
- Local evidence: build/verification/navigation-timing.json, navigation-next-phone.webm, navigation-next-390.png, navigation-next-768.png, navigation-next-1440.png and navigation-proof.html. Preview recorder timed out and the shared browser then timed out during evaluation; headless Edge captured the local evidence.
- Hosted baseline was observed only; the optimization has not been deployed. A cold first patient, unfinished preload or rapid skipping can still wait for the network. Existing query freshness and mutation invalidation semantics are unchanged.


## Doctor table selection, 2026-11-13

Inspected the doctor roster, navigation and report routes. The dashboard now uses only a table with Action after OP number. A row selects one patient and enables Reports. Missing or blank OP numbers cannot be selected. Reports resets to the selected row on entry so an earlier report-picker choice cannot override it.

Seven focused doctor table tests passed, including four-label containment at 100%/200% text scale, column order, Reports gating, missing OP numbers and actual-shell navigation from DEMO01 to DEMO02 without entering patient detail. Focused Dart analysis passed. Local browser evidence at phone/tablet/desktop sizes used synthetic records and production screen widgets. Doctor screenshots are saved under build/verification/doctor-selected-row-phone.png and doctor-selected-reports-phone.png. Hosted deployment and hospital acceptance remain unverified.

## Patient dose history and calendar, 2026-11-13

Inspected the patient recent-dose and calendar screens/repositories, calendar controller and shared recording-state service. Dosage Management removes the older-dose section and pagination while retaining the existing seven-day list. Patient and doctor calendars share a widget and state calculation. The additive dosage-calendar dose_history payload extends history to therapy start; legacy fields are preserved. No persistence model or authorization change was made.

Four patient workflow cases and three shared calendar widget cases passed. They cover recent-only doses at 390/768/1440 widths and month navigation back to February. Backend TypeScript build and seven recording-state tests passed, including identical overlapping doctor/patient calendar states and retained older gaps. The complete combined suite at this point passed 181 Flutter tests. Local browser proof uses synthetic records in build/verification/patient-recent-doses-phone.png and patient-calendar-february-phone.png.

Documentation validation, strict MkDocs build, property catalogue validation and whitespace checks passed. API operations remain 122, models remain 20, OpenAPI copies are identical, and OpenAPI lint passed with 106 existing warnings. Mermaid and Structurizr inputs did not change. The UI detector returned no findings. Deploy the additive backend field before the patient calendar client. Hosted acceptance and database-backed controller integration remain unverified; historical scheduling still uses the current weekly prescription.

## Doctor web table row containment, 2026-11-13

Inspected the shared attention chips and doctor table. Table cells now use a padded, minimum-height Column instead of Wrap, so intrinsic row sizing contains all labels. Cards retain wrapping. A synthetic preview uses the production DoctorPatientTable without a backend or patient data.

- Two widget regression checks passed at 100% and 200% text scale. They check all four chip bounds, vertical padding, separation from the next patient, and absence of layout exceptions.
- Focused Dart analysis passed with no issues. The UI detector returned no findings.
- Documentation contract validation and strict MkDocs build passed. OpenAPI lint passed with 106 existing warnings; API copies remain identical. Mermaid and Structurizr inputs did not change.
- Release web preview build passed. Headless Edge rendered the production table with synthetic patients; the inspected 1440x1000 screenshot shows all four labels above the row divider, followed by one-reason and no-attention rows. Local evidence: `build/verification/attention-table.png`.
- Shared preview capture was unavailable because the desktop browser produced no frames. Local browser evidence uses synthetic fixtures, not a deployed or authenticated patient workflow. Production deployment and hospital acceptance remain unverified.


## GCP Docker image tutorial, 2026-11-01

Reviewed the backend Dockerfile, environment example, readiness implementation, existing deployment manual and Google Cloud provider guidance. Added an illustrated account-neutral image build/copy and Cloud Run tutorial. No cloud deployment or provider connectivity was exercised.

`python scripts/docs/validate_docs.py` passed with 111 links, 122 matching API operations, 20 matching models and identical OpenAPI copies. `mkdocs build --strict` passed; the existing unlisted property audit page remains informational. OpenAPI lint passed with 106 warnings. `git diff --check` passed. Mermaid and Structurizr inputs did not change.

## GCP database and storage research, 2026-10-28

Inspected current models, database connection, account/policy transactions, statistics aggregations, file upload/purge integration, installed MongoDB driver tree, and accepted database/file ADRs before writing the [research comparison](gcp-database-storage-research.md). Provider capabilities and pricing models were checked against linked primary documentation. Recommendations remain proposals; no application, API, persistence schema, credentials, cloud resources or production data changed.

- `python scripts/docs/validate_docs.py` passed: 109 local links, 122 matching API operations, 20 matching models, identical OpenAPI copies and six parsed workflow files.
- `mkdocs build --strict` passed. It reported the existing unlisted `reference/property-implementation-audit.md` page as informational output.
- `npm.cmd run lint:openapi --prefix backend` passed with 106 existing warnings.
- `git diff --check` passed. Mermaid and Structurizr inputs did not change, so their render/CLI checks were not rerun.
- No runtime migration, compatibility benchmark, backup restoration or monthly-cost estimate was performed. Required evidence is tracked in [open questions](open-questions.md#gcp-database-and-storage-evaluation-2026-10-28). Unrelated working-tree changes were preserved.

## Vercel GitHub configuration, 2026-10-21

Inspected Flutter source, both Vercel rewrite files, frontend CI, and existing deployment documentation before saving settings in the existing `vitalinkwebapp` project. The dashboard confirms the GitHub repository, Production branch `main`, root `frontend`, output `build/web`, and custom Flutter 3.44.8 install/build commands. The user selected Cloud Run. A manual Git-based production build was started from pushed commit `099edc42288b12a5f29aec2070bb62cc9e3c3c2e`, without committing or pushing local edits.

`python scripts/docs/validate_docs.py` passed with 90 local links, 117 matching API operations, 18 matching models, identical OpenAPI copies, and 6 parsed workflow YAML files. `mkdocs build --strict` passed. `npm.cmd run lint:openapi --prefix backend` passed with 106 existing warnings. `git diff --check` passed. No OpenAPI, Mermaid fences, or Structurizr inputs changed.

The Cloud Run `/health/live` probe returned HTTP 200. An OPTIONS request to `/api/v1/auth/login` from `https://vitalinkwebapp.vercel.app` returned HTTP 204 with `Access-Control-Allow-Origin` equal to that origin and POST included in the allowed methods. This verifies production-origin preflight, not an authenticated workflow or Preview origins.

Git-based production deployment `9r4rM5Zh8vFHXZdkZoqXC1ucM5gn` reached Ready in 2m 55s. Logs confirm `Built build/web` and deployment completion. Production `/`, `/flutter_bootstrap.js`, and `/main.dart.js` returned HTTP 200 with HTML/JavaScript content types. The 4,470,429-byte main bundle contains the selected Cloud Run hostname. A live Zen browser check rendered the Welcome Back login screen with username/password controls. A later push-triggered build and authenticated application acceptance were not exercised.

This page records the reproducible validation contract and the results observed against source commit `b73965c` on 2026-08-04.

## Commands

From the repository root:

```powershell
python -m pip install -r requirements-docs.txt
python scripts/docs/validate_docs.py
python scripts/docs/extract_mermaid.py --output build/mermaid-validation.md
npx.cmd -y puppeteer browsers install chrome-headless-shell
npx.cmd -y @mermaid-js/mermaid-cli -p scripts/docs/puppeteer-config.json -i build/mermaid-validation.md -o build/mermaid-rendered.md
docker run --rm -v "${PWD}/docs/architecture:/usr/local/structurizr" structurizr/cli:2025.11.09 validate -workspace /usr/local/structurizr/workspace.dsl
mkdocs build --strict
```

OpenAPI is additionally linted with the backend's pinned dependency tree:

```powershell
cd backend
npm.cmd run lint:openapi
```

## What `validate_docs.py` checks

- local Markdown targets and section anchors;
- MkDocs navigation target existence;
- OpenAPI parsing, version, response presence, and exact duplicate-copy equality;
- exact canonical route parity with all Express router declarations plus the API version index;
- exact entity-marker parity with all Mongoose model declarations under `backend/src/models/`;
- non-empty Structurizr workspace and required view keys;
- required documentation files and the root `AGENTS.md` contract;
- YAML syntax for every checked-in GitHub Actions workflow.

## Observed results

| Check | Result | Evidence |
| --- | --- | --- |
| MkDocs strict build | Pass | Material site built successfully; the CLI emitted only its upstream MkDocs 2.0 advisory |
| Local link validation | Pass | 41 local targets/anchors checked; MkDocs emitted no unresolved-link messages after correction |
| OpenAPI parse/lint | Pass with warnings | Redocly reports a valid description and 104 non-blocking quality warnings, principally missing `operationId` and standard 4xx responses |
| API route comparison | Pass | 114 implemented canonical operations = 114 OpenAPI operations |
| Entity comparison | Pass | 18 discovered Mongoose models = 18 documented model markers |
| Mermaid parse/render | Pass | All 23 Mermaid fences extracted and rendered by Mermaid CLI |
| Structurizr validation | Pass | `workspace.dsl` validated with the pinned `structurizr/cli:2025.11.09` image |
| Backend documentation copy parity | Pass | `docs/api/openapi.yaml` is byte-for-byte identical to `backend/docs/api/openapi.yaml` |
| GitHub Actions YAML syntax | Pass | All 6 workflow YAML files parsed |

Runtime application tests are reported separately from documentation validators. A documentation build does not prove a live deployment, provider account, backup, or clinical end-to-end path.

## Administrator lifecycle and audit fixes, 2026-09-28

Validated local working-tree changes for findings B1-B5. Database tests used disposable Docker MongoDB instances, including a real replica set for transaction rollback and concurrency checks. No shared deployment or database was changed.

| Check | Result | Evidence |
| --- | --- | --- |
| Backend TypeScript build | Pass | `npm.cmd run build --prefix backend` |
| Admin, authentication, and new critical regression suites | Pass | 167 tests passed with `npm.cmd test --prefix backend -- --runInBand admin-critical-regressions admincontroller authcontroller` |
| Final hospital security-version regression and admin routes | Pass | 118 tests passed with `npm.cmd test --prefix backend -- --runInBand admin-critical-regressions admincontroller` after preserving suspension security-version bumps |
| Final transactional guard writes and related checks | Pass across runs | The six-suite run covering critical regressions, runtime configuration, lifecycle enforcement, RBAC, admin access, and protected surfaces passed 62/63 tests. The sole failure was an idle HTTP socket reset in the RBAC probe after source compilation. Its test client now disables keep-alive; all 6 RBAC tests passed on rerun. The remaining 5 suites passed, including all 11 critical regressions after the final transaction guard change |
| Flutter access, permission UI, and confirmation tests | Pass | 34 tests passed with `flutter.bat test test/features/admin/admin_access_controller_test.dart test/features/admin/admin_permission_ux_test.dart test/core/widgets/admin/admin_action_confirmation_test.dart` from `frontend/` |
| Documentation contract | Pass | `python scripts/docs/validate_docs.py`: 53 local links, 114 implemented/documented operations, 18 implemented/documented models, identical OpenAPI copies, 6 workflow YAML files |
| MkDocs strict build | Pass | `mkdocs build --strict` |
| OpenAPI lint | Pass with warnings | `npm.cmd run lint:openapi --prefix backend`: valid description, 104 non-blocking warnings |
| Mermaid | Pass | Extracted and rendered all 27 diagrams using the commands above |
| Structurizr | Pass | Pinned `structurizr/cli:2025.11.09` validated the workspace |
| Whitespace/diff integrity | Pass | `git diff --check` |

The new regressions cover patient-write rollback, expected-state rejection, shared individual/batch transitions, doctor security-version changes, cleanup failure after commit, tenant audit visibility after actor transfer, immutable event scope, platform hospital and administrator-transfer events, suspension/reactivation without restoring independently disabled accounts, stale login snapshot rejection, authenticated maintenance recovery, and omission of patient searches/identifiers from real HTTP access logs.

Maintenance was verified through HTTP enable, fresh login, authenticated bootstrap, configuration read, disable, and normal route recovery. Flutter access/navigation tests passed separately. A complete browser reload through the deployed portal and production index/migration rollout remain unverified; see [open questions](open-questions.md#lifecycle-and-audit-rollout-verification-2026-09-28).

## Backend dependency compatibility, 2026-09-28

After pinning Mongoose 8.24.4, `npm.cmd run build` and six focused unit suites passed (51 tests). `npm.cmd audit --omit=dev --audit-level=high` reported zero vulnerabilities. Documentation validation, the strict MkDocs build, and OpenAPI lint passed; OpenAPI lint retained 104 pre-existing warnings. The full backend suite could not complete because Docker Desktop's Linux engine was unavailable to Testcontainers. Database-backed runtime compatibility remains unverified in this run. Mermaid and Structurizr inputs did not change.

With Docker Desktop's Linux engine available, the full backend suite passed: 42 suites and 649 tests using `npm.cmd test -- --runInBand` from `backend/`. The backend TypeScript build also passed. The follow-up fixes made audit middleware tolerate a response without `locals` and made the challenge-retention test assert the TTL index contract without depending on Mongoose's default `background` option.

## Account mutation dialogs, 2026-09-29

The administrator account edit and invitation dialogs, doctor registration, and patient onboarding were checked in the local Flutter tree. The focused administrator permission UI suite passed 21 tests, and the new one-time credential acknowledgment widget test passed. `dart analyze` reported no issues for the changed widgets and test. The Impeccable detector returned no findings for the changed Flutter widgets. `python scripts/docs/validate_docs.py` passed with 53 local links, 115 matching API operations, 18 matching models, and identical OpenAPI copies. `mkdocs build --strict` passed. OpenAPI lint reported a valid description with 104 existing warnings. Structurizr validation passed. Mermaid extraction and CLI rendering passed for all 27 diagrams. These are local checks; no live administrator, doctor, or patient account was created.

## Patient directory projection, 2026-09-29

The admin patient directory now returns a field-allowlisted profile. The focused database-backed `admincontroller` pagination and projection test passed (1 test), as did the backend TypeScript build, `python scripts/docs/validate_docs.py` (115 routes, 18 models, identical OpenAPI copies), `mkdocs build --strict`, OpenAPI lint (valid, 104 warnings), Mermaid extraction and rendering (27 diagrams), Structurizr validation, and `git diff --check`. The broader backend suite was not run for this scoped change.

## Session inventory and administrator step-up, 2026-09-29

The local backend build passed. The final full backend run passed 42 suites and 651 tests. The database-backed regression tests include missing or incorrect step-up rejection, single-use TOTP for account transfers, denial of MFA reset and policy writes without verification, caller-owned session inventory, and selective revocation. The Flutter administrator permission suite passed 22 tests, including the verification prompt and session list/revoke flow. The administrator repository, login repository, and patient repository suites passed another 22 tests, including verification-header forwarding. Dart analysis reported no issues in the changed application and administrator test files. The Impeccable detector returned no findings for the changed administrator UI files.

Documentation checks passed: `python scripts/docs/validate_docs.py` found 117 matching implemented and documented operations, 18 matching models, and byte-identical OpenAPI copies; `mkdocs build --strict` succeeded; OpenAPI lint found a valid contract with 106 non-blocking quality warnings; Mermaid extraction and rendering completed for 27 diagrams; Structurizr validation succeeded; `git diff --check` found no whitespace errors. Production gateway header redaction and live multi-device behavior remain unverified; see [open questions](open-questions.md#session-visibility-and-step-up-rollout-verification-2026-09-29).

## Backend-only Docker with Atlas, 2026-10-07

Initially validated the standalone Compose path before the Redis-container follow-up below, shared image configuration, Node 24 CI/CD runtime, and affected deployment documentation locally. No Atlas application startup, shared migration, or administrator seeding was performed.

| Check | Result | Evidence |
| --- | --- | --- |
| Compose configuration | Pass | Docker Compose 5.5.1 rendered the template with synthetic values: exactly one backend service, Atlas URI, raw dollar signs/quotes/Firebase JSON retained in the generated configuration, fixed container port 3000, localhost host ports 3000 and 3001, init process and 30-second stop grace period. Missing `.env.docker` was rejected. Temporary synthetic runtime files were removed |
| Backend build | Pass | `npm run build --prefix backend`; TypeScript and alias rewriting also passed under Node 24.21.0 using `npx --package=node@24` |
| Focused configuration tests | Pass | Node 24 Jest run: `fileassetconfig`, `firebaseconfig`, and `twilioconfig`; 3 suites, 16 tests |
| Runtime dependency smoke check | Pass | Node 24 imported Firebase Admin, MongoDB, Mongoose, Express, and native bcrypt; bcrypt hash/compare succeeded on the local Linux host |
| Image health command | Pass locally | The exact Dockerfile probe was executed under Node 24 against a disposable local HTTP server: `/health/ready` HTTP 200 exited 0, HTTP 503 exited 1, and refused connection exited 1 |
| Documentation contract | Pass | `python scripts/docs/validate_docs.py`: 71 local links, 117 matching API operations, 18 matching models, identical OpenAPI copies, 6 workflow YAML files |
| MkDocs strict build | Pass | `mkdocs build --strict` using the repository documentation requirements in an isolated temporary virtual environment |
| OpenAPI lint | Pass with warnings | `npm run lint:openapi --prefix backend`: valid contract, 106 existing quality warnings |
| Mermaid | Pass | All 27 diagrams extracted and rendered with Mermaid CLI 12.0.0 and local Chromium using the repository headless flags |
| Structurizr | Pass | Structurizr CLI 2025.11.09 `validate -workspace docs/architecture/workspace.dsl`; downloaded release CLI used directly with a checksum-verified temporary Java 21 runtime because Docker access was unavailable |
| Whitespace integrity | Pass | `git diff --check` |
| Docker image build and live Atlas readiness | Unverified | `docker build --target runtime -t vitalink-backend:validation backend` failed before building because this session cannot access `/var/run/docker.sock`. No populated backend/deployment environment file was present at this initial check |

Local dependency imports do not validate Alpine native binaries or actual container shutdown. Those checks require building and running the image with the intended Atlas and provider settings; see [open questions](open-questions.md#standalone-docker-and-atlas-verification-2026-10-07) and the [backend Docker runbook](../operations/backend-docker-runbook.md).

### Supplied development configuration follow-up

User-supplied environment values were saved only to the ignored `backend/.env.docker` file with mode 0600. Development mode, administrator MFA flag, FCM, and notification-delivery flags were preserved. The JWT inline comment was removed for raw env-file compatibility; a CORS origin's trailing slash was removed to match browser origins; `TRUST_PROXY=false` was selected for direct localhost HTTP access.

`docker compose -f backend/compose.yaml config --quiet` passed with the populated file. Under Node 24, the compiled backend configuration loaded with no missing development requirements; Firebase JSON/private-key parsing and local messaging initialization passed. The native MongoDB client authenticated and executed only `{ping: 1}` against the configured Atlas database, then closed. Atlas SRV lookup returned three records. No application server, schedulers, migrations, seeds, or push deliveries were run. The supplied Render-style Redis internal hostname failed local DNS lookup; no external URL has been supplied or verified. Docker daemon access remains denied, so container runtime verification is still pending.

The documentation contract and strict MkDocs build passed again after adding environment-conversion and Render Redis guidance. OpenAPI, Mermaid, and Structurizr inputs did not change in this follow-up.

### Container Redis follow-up

The user requested Redis as a container. The standalone stack now defines `backend` and `redis`, with Redis append-only data on a named volume and backend startup gated on Redis health. Compose overrides `REDIS_URL` with `redis://redis:6379`. Only the Redis URL and notification-delivery setting were updated in the ignored development runtime file; Atlas/provider credentials and mode 0600 were retained. ADR-0012 supersedes the earlier external-Redis placement without rewriting ADR-0011's history.

| Check | Result | Evidence |
| --- | --- | --- |
| Compose configuration | Pass | Docker Compose 5.5.1 rendered exactly `backend` and `redis`; verified internal Redis URL, preserved Atlas/development/FCM settings, enabled delivery, `service_healthy` dependency, Redis ping probe, append-only/every-second fsync/noeviction command, named `/data` volume, common network, no published Redis port, no backend secrets injected into Redis, and API host ports 3000/3001 |
| Hosted Redis override | Pass | A temporary env-file override supplied a stale hosted Redis URL; Compose still selected the container URL. Temporary files were removed |
| Runtime file isolation | Pass | `backend/.env.docker` remains Git-ignored, uses container Redis, enables delivery, and has mode 0600 |
| Documentation contract | Pass | `python scripts/docs/validate_docs.py`: 77 local links, 117 matching API operations, 18 matching models, identical OpenAPI copies, 6 workflow YAML files |
| MkDocs strict build | Pass | `mkdocs build --strict` |
| OpenAPI lint | Pass with warnings | Valid contract; 106 existing warnings. API inputs unchanged |
| Mermaid | Pass | All 28 diagrams extracted and rendered, including the standalone backend/Redis/Atlas deployment |
| Structurizr | Pass | Structurizr CLI 2025.11.09 validated the updated standalone Redis deployment model using the temporary Java 21 runtime |
| Whitespace integrity | Pass | `git diff --check` |
| Stack startup | Unverified | `docker compose -f backend/compose.yaml up --build -d --wait --wait-timeout 120` failed before container creation because `/var/run/docker.sock` access is denied. Non-interactive sudo also requires a password |

No application source, API payload, model schema, or index changed. Redis runtime connectivity/persistence, actual queue processing, container-to-Atlas connectivity, and full readiness remain unverified. No shared Redis state or Atlas data was migrated, and no background delivery was started by these local checks.

## PR #50 Backend CI dependency audit, 2026-10-11

Reproduced the failing `backend` job before edits with Node 24.21.0 and npm 11.19.0, matching the hosted job runtime. `npm audit --audit-level=high` exited 1 locally with 47 vulnerability entries (6 moderate, 39 high, 2 critical). The hosted log failed at that same step before build/tests; advisory counts changed since the 2026-10-07 run.

Compatible lockfile updates cover axios, proxy-addr, undici, gRPC, busboy, handlebars, ip-address, and the brace-expansion override; tsc-alias also updates within its declared range. Nodemon moves to development dependencies. The new gate preserves a strict production audit and a full-tree high/critical audit with the exact-path, expiring exception described in [ADR-0013](../decisions/0013-time-limited-development-audit-exception.md). The raw full-tree audit still reports 39 entries (5 moderate, 34 high); all high entries derive from the one unpatched development `braces` advisory.

| Check | Result | Evidence |
| --- | --- | --- |
| Clean dependency installation | Pass | `npm ci` under Node 24.21.0 / npm 11.19.0, using the refreshed lockfile |
| Production dependency audit | Pass | `npm audit --omit=dev --audit-level=high`: zero vulnerabilities |
| Combined dependency gate | Pass | `npm run audit:dependencies`; without the exception the full-tree branch exited 1, and with the reviewed policy it passed |
| Backend build | Pass | `npm run build`: TypeScript and tsc-alias |
| Tests independent of containers | Pass | `node node_modules/jest/bin/jest.js --runInBand --runTestsByPath` with the 31 test files that import neither Testcontainers nor the replica-set helper: 243 tests passed |
| Audit policy regressions | Pass | Included 8 tests using synthetic npm reports and the real audit-ci parser: allowed path before expiry; rejection of different high/critical advisories, unreviewed paths, a direct vulnerable dependency, the deadline, and registry errors; moderate threshold preserved |
| Documentation contract | Pass | `python scripts/docs/validate_docs.py`: 83 local links, 117 matching API operations, 18 matching models, identical OpenAPI copies, 6 workflow YAML files |
| MkDocs strict build | Pass | `mkdocs build --strict` in a temporary environment using `requirements-docs.txt` |
| OpenAPI lint | Pass with warnings | `npm run lint:openapi`: valid contract, 106 existing quality warnings |
| Whitespace integrity | Pass | `git diff --check` |
| Full Jest coverage / container tests | Unverified | `docker ps` was denied access to `/var/run/docker.sock`; the 12 container-dependent suites were not rerun and the full CI coverage threshold was not established locally |
| Hosted Backend CI rerun | Unverified | Local results establish the gate fix, not a new hosted run |

OpenAPI, Mermaid fences, and Structurizr inputs did not change. No application startup, shared database access, migrations, or provider deliveries were performed. The APK missing-secret failure is outside this backend fix. Follow-up requirements are recorded in [open questions](open-questions.md#backend-ci-audit-follow-up-2026-10-11).

## Administrator self-service password entry, 2026-10-21

The Personal Security page now links to the existing authenticated password-change screen independently of MFA loading. The focused Flutter administrator permission UI suite passed all 22 tests. The Impeccable detector reported no findings. Documentation validation passed with 90 links, 117 matching operations, 18 matching models, and identical OpenAPI copies; the strict MkDocs build and diff whitespace check passed. No API, model, Mermaid, or Structurizr inputs changed. No account password was changed. Browser rendering and hosted deployment are unverified.

## Administrator security navigation repair, 2026-10-21

A Zen browser check of the deployed dashboard reproduced the missing Personal Security sidebar item. The previous password-button change left its page unreachable. The dashboard now registers Personal Security for every administrator role without requiring platform or tenant management capabilities. All 25 administrator permission UI tests passed, including three regressions that select the sidebar item and follow Change password to its named route for App Admin, Hospital Admin, and Auditor. Documentation validation, strict MkDocs build, and the Impeccable detector passed. API, model, Mermaid, and Structurizr inputs did not change. No password was submitted. Post-deployment sidebar verification is pending.

## GCP deployment manual verification 2026-10-22

Inspected the Dockerfile, excluded build files, runtime configuration and readiness implementation, server startup, reminder scheduler, Redis and Filebase adapters, frontend routes, CI workflows, and existing deployment guidance. Added the Cloud Run operations manual and matching 12-page Word edition under ignored deliverables/gcp-deployment. Google Cloud documentation was checked for build context, injected PORT, Secret Manager roles, background billing, minimum instances, and revision rollback. No deployment settings or application behavior changed.

Documentation validation passed with 92 local links, 117 matching operations, 18 matching models, identical OpenAPI copies, and six workflow YAML files. The strict MkDocs build passed. OpenAPI lint passed with 106 existing warnings. Mermaid and Structurizr inputs did not change. The packaged DOCX renderer failed because LibreOffice was absent; Word exported the final document to a QA PDF and bundled Poppler rendered all 12 pages to PNG. Every page was visually reviewed; the final rerender changed only pages 1 and 5, which were reviewed again. Live service configuration, networking, IAM, billing, deployment, rollback, and clinical acceptance were not exercised for this authoring task.

## Doctor attention and monthly dose history, 2026-10-25

- Backend TypeScript build passed. Six attention/date/recording unit tests passed with `npm.cmd test --prefix backend -- --runInBand doctor-attention`.
- All 157 Flutter tests passed, including new month-default, day-selection, range-navigation, unavailable-history, review-sheet exit-animation, and failed-save retry tests. Focused Dart analysis of the changed doctor screens, models, widgets, and shared report card passed with no issues.
- Real HTTP acceptance against an isolated native local MongoDB replica set passed: roster summary projection, patient-specific targets, complete monthly history, explicit review and queue clearing, rejection of client-supplied reviewer IDs, unknown historical review state, cross-hospital read/write rejection, and new uploads pending without automatic critical classification. Acceptance used fictional local patients and restored their sample report state afterward.
- Docker Desktop could not start because its inference listener failed. The full Docker/Testcontainers backend suite was not run in this task. The native MongoDB preview is a separate disposable local database; no hosted/shared database or deployment was modified.
- Documentation contract passed with 117 matching API operations, 18 model markers, and byte-identical OpenAPI copies. Strict MkDocs build and OpenAPI lint passed; lint retained 106 warnings. All 28 Mermaid diagrams rendered. Structurizr inputs did not change, so its Docker validator was not rerun. `git diff --check` passed.
- The running Flutter web app was inspected with the local doctor account: attention categories, individual target context within patient records, monthly dose states, and calendar navigation were verified. The final overview shows only attention labels, and the calendar footer text is removed. Hospital acceptance and production rollout remain unverified.


## Runtime presentation properties, 2026-10-27

Implemented a public versioned property snapshot, administrator draft/save/publish/restore workflow, separate public image uploads, Flutter bundled defaults and scoped cache, startup/resume refresh, shared branding images, supported theme colors, and routine server notification templates. The catalogue contains 881 properties. Stable route/API/permission identifiers and clinical enforcement remain in code. No hosted database, deployment, provider account or real patient record was changed.

| Check | Result | Evidence |
| --- | --- | --- |
| Backend TypeScript build | Pass | `npm.cmd run build --prefix backend` |
| Complete backend suite | Pass | 45 suites, 676 tests with `npm.cmd test --prefix backend -- --runInBand`; isolated Docker MongoDB/Redis fixtures |
| Complete Flutter suite | Pass | 166 tests with `flutter test --no-pub` from frontend |
| Static analysis | Pass | `dart analyze --format machine frontend/lib frontend/test`; no diagnostics after lint cleanup |
| Release web build | Pass | `flutter build web --release --no-pub`; generated build/web and successful Wasm dry run |
| Property catalogue | Pass | `python scripts/properties/sync.py --check`; identical JSON defaults, generated Dart map, and valid static consumers |
| Documentation contract | Pass | 122 matching API operations, 20 matching models, identical OpenAPI copies, six workflow YAML files |
| Strict MkDocs build | Pass | `mkdocs build --strict` |
| OpenAPI lint | Pass with existing warnings | `npm.cmd run lint:openapi --prefix backend`; 106 warnings |
| Mermaid | Pass | All 28 diagrams extracted and rendered |
| Structurizr | Pass | `structurizr/cli:2025.11.09 validate` |
| Editor layout and permissions | Pass | Draft/search/save, read-only controls and desktop/mobile widget checks; mechanical UI detector returned no findings |
| Diff whitespace | Pass | `git diff --check` |

New integration coverage verifies unpublished drafts remain private, public reads do not create state, ETag revalidation, concurrent-edit conflict rejection, atomic publication, rollback to initial defaults, protected management endpoints, service-level role/read-only restrictions, image content addressing and public bytes, image limits, template placeholder integrity, and exact maintenance exemptions. Flutter coverage verifies offline cached startup, background-refresh persistence, absence of auth headers on public requests, invalid/stale snapshot rejection, bundled fallback and form-state preservation across property changes.

Production rollout, real-device offline/resume behavior, external image hosting and end-to-end acceptance on the deployed application remain unverified. Configuration is global; hospital-specific overrides, installed launcher/splash metadata and unreferenced-image cleanup are not implemented.


## Runtime property follow-up, 2026-10-28

Compared the runtime-property behavior with the original plan and corrected missed patient/report headings, conditional ETag refresh with browser CORS support, forced refresh during an existing pre-publication request, and acceptance of nonexistent uploaded-logo references. The catalogue now contains 884 properties. The linked application-properties runbook and implementation follow-up describe remaining scope explicitly.

- Full Dart analysis of frontend/lib and frontend/test passed with no diagnostics. Backend TypeScript build passed.
- All 168 Flutter tests passed, including new cached-304 and forced-refresh ordering regression tests.
- All 11 app-properties MongoDB/HTTP integration tests passed against an isolated Docker fixture. New coverage verifies missing uploaded-image rejection and browser access to conditional-request headers.
- Documentation contract passed with 122 matching operations, 20 matching models and identical OpenAPI copies. Strict MkDocs build passed; OpenAPI lint passed with 106 existing warnings. Mermaid and Structurizr inputs did not change in this follow-up.
- The optional CodeRabbit review was unavailable: the installer rejected Windows Git Bash, and WSL had no /bin/bash. No CodeRabbit review result is claimed.

These checks do not establish live deployment, hospital-specific overrides, device acceptance, remote typography or locale support.

## Client branding completion, 2026-10-28

Inspected Flutter startup, API bootstrap, theme, property cache, shared headers, login artwork, administrator navigation/editor/repository, backend SystemConfig, AppProperties publication, BrandAsset storage/controllers, and existing configuration documentation. The existing runtime-property service already supports application name, colors and logo publication. This change reuses that service, connects the published hospital logo to administrator navigation, and shares image resolution with the draft preview so both logos render against local HTTP or deployed APIs.

| Check | Result | Evidence |
| --- | --- | --- |
| Focused Flutter regression tests | Pass | 38 tests covering property cache/refresh, atomic validation, editor drafts, administrator permissions, branding updates without losing form edits, remote-image fallback and phone/tablet/desktop navigation; run with `--dart-define=API_BASE_URL=http://127.0.0.1:3000` |
| Preview visual checks | Pass | Three editor tests rerun with screenshot capture and Flutter SDK Roboto/MaterialIcons fonts; inspected 1440x1000 and 390x844 captures with both logos and no layout exceptions |
| Dart analysis | Pass | `dart analyze --format machine lib test` from `frontend`; focused analysis also passed after the screenshot font-loader addition |
| Flutter release web build | Pass | `flutter build web --release --no-pub --dart-define=API_BASE_URL=http://127.0.0.1:3000`; Wasm dry run also succeeded. This is a local validation build |
| Backend TypeScript build | Pass | `npm.cmd run build --prefix backend` |
| Property catalogue | Pass | `python scripts/properties/sync.py --check`; 884 defaults and static consumers match |
| Documentation contract | Pass | `python scripts/docs/validate_docs.py`; 122 matching API operations, 20 matching models and byte-identical OpenAPI copies |
| Strict MkDocs build | Pass | `mkdocs build --strict` |
| OpenAPI lint | Pass with existing warnings | `npm.cmd run lint:openapi --prefix backend`; valid contract, 106 warnings |
| UI detector | Pass | Impeccable mechanical detector returned no findings for the three changed Flutter implementation files |
| Whitespace integrity | Pass | `git diff --check` |
| MongoDB integration suite | Not rerun | Docker Desktop's Linux engine pipe was unavailable. Backend implementation, API contracts and persistence did not change |

No API, persistence, Mermaid or Structurizr inputs changed, and no new architectural decision supersedes ADR-0016. No production configuration, client image, database, account or deployment was changed. Deployment, installed-device refresh/offline behavior, client-specific artwork/contrast and tenant-specific branding limits are recorded in [open questions](open-questions.md#client-branding-acceptance-2026-10-28). Unrelated pre-existing working-tree changes were preserved.

## Backend CI dependency repair, 2026-10-28

GitHub Actions run `40561306997` failed at the production audit before build/tests. Reproduced `npm run audit:dependencies` exiting 1 under local Node 24.15.0/npm 11.12.1 with four high and two moderate production findings. Updated only compatible lockfile resolutions for body-parser, follow-redirects, multer, Zod, qs and ip-address, with body-parser's content-type/iconv-lite dependencies. The full-tree audit then exposed high findings in development-only undici; its 7.30.1 patch resolves that second blocker. No audit threshold, allowlist, manifest dependency range, application API, schema or workflow changed.

- Clean `npm ci --no-audit --fund=false` succeeded. Backend TypeScript build and OpenAPI lint passed; lint retained 106 warnings.
- The complete `npm run audit:dependencies` gate passed after the final patch: zero production vulnerabilities, zero high/critical full-tree findings, and seven low development findings. The pre-existing expiring exception is unchanged; audit-ci reported its paths unused by the current registry report.
- All 32 backend suites that do not require container fixtures passed, totaling 249 tests, including validation, file handling, route enforcement, runtime configuration and the eight audit-policy regression cases.
- `flutter analyze --no-pub` passed and the complete Flutter suite passed all 170 tests, including the branding changes. Property catalogue validation passed for all 884 defaults.
- Documentation validation, strict MkDocs build, OpenAPI copy parity and whitespace checks passed. No Mermaid or Structurizr inputs changed.

Local Docker remains unavailable, so the complete container-backed coverage run requires the hosted workflow. Hosted checks for the pushed commit must be distinguished from these local results. Application deployment, real-device branding acceptance and client artwork remain outside this CI repair; see [client branding acceptance](open-questions.md#client-branding-acceptance-2026-10-28).

## Patient and doctor localization, 2026-12-20

Implemented English plus Tamil (`ta`), Kannada (`kn`), Malayalam (`ml`), Telugu (`te`), and Hindi (`hi`) localization across onboarding, authentication/OTP, patient workflows, doctor workflows, in-app notifications, and PHI-free push payloads while locking administrator portals, administrator MFA challenges, and administrator push notifications to English ([ADR-0020](../decisions/0020-patient-and-doctor-localization.md)). Added `PUT /api/v1/auth/me/language`, `User.preferred_locale`, canonical `HealthLog.symptom_codes`, bundled Noto Sans Indic fonts with `IndicFontFallback` on `GoogleFonts` text styles, upfront `intl` date-symbol initialization with `'en_US'`-pinned wire dates, and Twilio Verify SMS `Locale` forwarding with single fallback retry on `404` / `400` (`60200`).

| Check | Result | Evidence |
| --- | --- | --- |
| Property catalogue check | Pass | `python scripts/properties/sync.py --check`: 891 defaults and all static Dart/backend references match |
| Localization ARB & server template check | Pass | `python scripts/properties/locales.py --check`: 708 messages validated across 6 locales (`en`, `ta`, `kn`, `ml`, `te`, `hi`) |
| Dart static analysis | Pass | `dart analyze lib test` from `frontend/`: no issues found |
| Complete Flutter test suite | Pass | `flutter test --no-pub`: 277 tests passed (including 6 new localization unit/widget tests in `test/core/config/localization_test.dart`) |
| Backend TypeScript build | Pass | `npm.cmd run build` from `backend/`: `tsc && tsc-alias` succeeded |
| Non-container backend Jest suites | Pass | 39 suites, 308 tests passed (including `tests/localization.test.ts`, `tests/pushpayload.test.ts`, `tests/twilioverifyservice.test.ts`, and `tests/otpservice.test.ts`) |
| Container-backed backend suites | Not run | Docker runtime unavailable on this Windows host; container-dependent integration suites (`authcontroller`, `notificationdelivery`, `patientcontroller`, `doctorcontroller`, etc.) must be verified in Backend CI |
| Documentation contract | Pass | `python scripts/docs/validate_docs.py`: 138 local links, 124 matching API operations, 20 matching models, byte-identical OpenAPI copies, 6 workflow YAML files |
| Strict MkDocs build | Pass | `mkdocs build --strict` |
| OpenAPI lint | Pass with existing warnings | `npm.cmd run lint:openapi` from `backend/`: valid OpenAPI document (108 warnings) |
| Mermaid validation | Pass | Extracted and rendered all 29 Mermaid diagrams via `@mermaid-js/mermaid-cli` |
| Structurizr validation | Not rerun | `docs/architecture/workspace.dsl` did not change |
| Whitespace integrity | Pass | `git diff --check` |

Bilingual clinical approval of Indic wording, Twilio Verify/TRAI DLT regional SMS template verification, live device/web visual checks, and hosted container-backed CI runs remain open release gates recorded in [open questions](open-questions.md#patient-and-doctor-localization-rollout-2026-12-20).
