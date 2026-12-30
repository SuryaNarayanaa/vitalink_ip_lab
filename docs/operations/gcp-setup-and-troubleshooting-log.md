# VitaLink GCP setup and troubleshooting log

Date: 2026-12-30 | Project: `gen-lang-client-0346067430` (`455291217215`) | Region: `europe-west1`

This operational log records every Google Cloud Platform (GCP) provisioning step, repository commit, verification check, and error encountered during the VitaLink GCP rollout from 2026-12-12 through 2026-12-30. It serves as a single reference for future deployments, debugging, and handover.

> **Security note:** No secret values, passwords, private keys, or patient records are stored in this document. All Secret Manager entries are referenced by name and version number only.

## Environment and identity inventory

| Resource | Identifier / Value | Notes |
| --- | --- | --- |
| GCP project | `gen-lang-client-0346067430` (number `455291217215`) | Owner-managed academic GCP project |
| Project owner account | `$OWNER_EMAIL` | Executes one-time IAM/API/resource bootstrap scripts |
| Developer account | `$DEPLOYER_EMAIL` | Manages CI/CD triggers, Secret Manager, Cloud Run, and bucket ops |
| Primary region | `europe-west1` (Belgium) | Cloud Run, Cloud Build, Artifact Registry, GCS, Memorystore |
| Firestore location | `eur3` (Europe multi-region) | Cloud Firestore Enterprise (MongoDB-compatible) |
| Artifact Registry | `europe-west1-docker.pkg.dev/gen-lang-client-0346067430/vitalink` | Docker repository for backend images |
| Private GCS bucket | `gs://vitalink-gen-lang-client-0346067430-files` | Uniform access, public-access prevention enforced, soft delete cleared |
| Cloud Run API service | `vitalink-api` (`https://vitalink-api-5hnsssdjga-ew.a.run.app`) | Revision `vitalink-api-00005-7jf`, 2 containers (`api` + `collector`), Firestore v2 + Redis v2 |
| Flutter Web | `vitalink-web` ([web origin](https://vitalink-web-5hnsssdjga-ew.a.run.app)) | Revision `vitalink-web-00001-jfj`, trigger `vitalink-web-main` |
| Cloud Build trigger | `vitalink-main` (`^main$`, `deploy/gcp/cloudbuild.yaml`) | Watches `backend/**,deploy/gcp/**` |
| Cloud Build SA | `vitalink-build@gen-lang-client-0346067430.iam.gserviceaccount.com` | Separated CI/CD builder identity |
| Cloud Run API SA | `vitalink-runtime@gen-lang-client-0346067430.iam.gserviceaccount.com` | Separated least-privilege backend runtime identity |
| Flutter Web SA | `vitalink-web@gen-lang-client-0346067430.iam.gserviceaccount.com` | Zero-privilege identity for Flutter Web Cloud Run service |
| Grafana reader SA | `vitalink-grafana-reader@gen-lang-client-0346067430.iam.gserviceaccount.com` | Keyless `roles/monitoring.viewer` identity |
| Firestore Enterprise DB | `vitalink` (UID `ea5ffc41-7c00-4a96-b8bf-6db9f70020b7`) | `MONGODB-OIDC` passwordless auth; live on `vitalink-api-00005-7jf` (`vitalink-MONGO_URI` v2) |
| Memorystore Redis | `vitalink-redis` (`europe-west1`, Basic 1 GiB, Redis 7.2, `DIRECT_PEERING`) | **READY** at `redis://<private-host>:6379`; API v2 Redis pin verified |

## Chronological rollout log

### Phase 1 — Initial owner bootstrap (`VitaLink_GCP_Setup.txt`, 2026-12-12)

Executed by the project owner in Google Cloud Shell.

- **APIs enabled:** `run.googleapis.com`, `cloudbuild.googleapis.com`, `artifactregistry.googleapis.com`, `iam.googleapis.com`, `secretmanager.googleapis.com`, `storage.googleapis.com`, `monitoring.googleapis.com`, `logging.googleapis.com`.
- **Developer roles granted (`$DEPLOYER_EMAIL`):** `roles/artifactregistry.admin`, `roles/cloudbuild.builds.editor`, `roles/run.developer`, `roles/logging.viewer`, `roles/monitoring.viewer`, plus `roles/iam.serviceAccountUser` on the default compute SA (`455291217215-compute@developer.gserviceaccount.com`).
- **Default Cloud Build SA:** granted `roles/cloudbuild.builds.builder`, `roles/run.admin`, `roles/artifactregistry.writer`, and `roles/iam.serviceAccountUser` on the runtime SA.
- **Private GCS bucket created:** `gs://vitalink-gen-lang-client-0346067430-files` in `europe-west1` (`STANDARD`, uniform bucket-level access, public-access prevention enforced), with `roles/storage.objectUser` granted to the developer and runtime SA.
- **Observability:** granted `roles/monitoring.metricWriter` and `roles/logging.logWriter` to the runtime SA; created `vitalink-grafana-reader` with `roles/monitoring.viewer` (no static keys).

### Phase 2 — Application and CI/CD implementation (2026-12-12)

- **Commit `144879e` (`feat(gcp): add GCS storage, loopback Prometheus metrics, and Cloud Run deploy scripts`):**
  - Added dual-provider GCS storage alongside legacy Filebase S3 (`backend/src/config/gcs-client.ts`, `backend/src/config/storage-provider.ts`, `FileAssetStorageProvider.GCS`).
  - Added loopback-only Prometheus HTTP duration histogram on `127.0.0.1:8080/metrics` (`backend/src/utils/metrics.ts`, enabled via `METRICS_ENABLED=true`, never exposed on ingress port `3000`).
  - Added `deploy/gcp/` automation (`owner-setup.sh`, `check_bucket.py`, `cloudbuild.yaml`, `release.sh`, `trigger.sh`, `verify.sh`, `build-web.sh`, `secrets.txt`, `grafana.json`) and [ADR-0017](../decisions/0017-gcp-cloud-run-gcs-and-prometheus-sidecar.md).
- **Commit `4aaa17b` (temporary fallback, later superseded):** temporarily defaulted `deploy/gcp/` scripts to the default compute SA and `--update-env-vars` while evaluating whether CI/CD could run without a second owner script.

### Phase 3 — Owner follow-up setup (`vitalink-gcp-followup-setup.txt`, 2026-12-24)

Executed by the project owner in Google Cloud Shell (completed with zero errors) to unlock fully independent, least-privilege CI/CD and keyless GCS signing.

- **API enabled:** `iamcredentials.googleapis.com` (required for keyless GCS v4 signed URLs via `iam.serviceAccounts.signBlob`).
- **Artifact Registry created:** Docker repository `vitalink` in `europe-west1`.
- **Separated service accounts created:** `vitalink-build` and `vitalink-runtime` (no static JSON keys).
- **GCS soft delete cleared:** ran `gcloud storage buckets update gs://vitalink-gen-lang-client-0346067430-files --clear-soft-delete` so permanent patient-file purge is not blocked by GCP's default 7-day soft-delete retention.
- **Additional developer roles granted:** `roles/run.admin`, `roles/secretmanager.admin`, `roles/cloudbuild.connectionAdmin`, `roles/serviceusage.serviceUsageViewer`, bucket-scoped `roles/storage.admin` (on `gs://vitalink-gen-lang-client-0346067430-files` only), and `roles/iam.serviceAccountUser` on `vitalink-build`, `vitalink-runtime`, and the default compute SA.
- **Service account bindings:**
  - Cloud Build service agent (`service-455291217215@gcp-sa-cloudbuild.iam.gserviceaccount.com`): `roles/secretmanager.admin` (for 2nd-gen GitHub connection tokens).
  - `vitalink-build`: `roles/cloudbuild.builds.builder`, `roles/logging.logWriter`, `roles/run.admin`, `roles/secretmanager.viewer`, `roles/artifactregistry.writer` on `vitalink`, `roles/iam.serviceAccountUser` on `vitalink-runtime`, and `roles/storage.legacyBucketReader` on the GCS bucket.
  - `vitalink-runtime`: `roles/monitoring.metricWriter`, `roles/logging.logWriter`, `roles/storage.objectUser` + `roles/storage.legacyBucketReader` on the GCS bucket, and `roles/iam.serviceAccountTokenCreator` on itself (keyless `signBlob`).
- **Commit `f7a05e3` (`chore(gcp): default CI/CD scripts to separated SAs and Secret Manager`):** flipped `deploy/gcp/release.sh`, `trigger.sh`, and `verify.sh` back to `vitalink-build`, `vitalink-runtime`, and `USE_SECRET_MANAGER=true`.
- **Developer Cloud Shell verification:** confirmed `iamcredentials.googleapis.com` enabled, Artifact Registry `vitalink` accessible, and `deploy/gcp/check_bucket.py` passed.

### Phase 4 — Secret Manager provisioning and malware scanner opt-out (2026-12-24)

- **Commit `5a64406` (`chore(gcp): allow explicit MALWARE_SCAN_ENABLED=false opt-out on Cloud Run`):**
  - Updated `backend/src/config/index.ts` so `MALWARE_SCAN_ENABLED` still defaults to `true` in production/staging, but allows explicit `MALWARE_SCAN_ENABLED=false` without requiring `MALWARE_SCAN_URL` while no HTTPS scanner service is deployed (magic-byte, MIME allowlist, size, and SHA-256 checks remain active).
  - Updated `deploy/gcp/release.sh` to set `MALWARE_SCAN_ENABLED=false` and trimmed `deploy/gcp/secrets.txt` from 11 to **9 secrets** (all pinned to version `1`):
    1. `vitalink-MONGO_URI`
    2. `vitalink-JWT_SECRET`
    3. `vitalink-ADMIN_TOTP_ENCRYPTION_KEY`
    4. `vitalink-FILE_ASSET_LEGACY_CUTOFF_AT`
    5. `vitalink-TWILIO_ACCOUNT_SID`
    6. `vitalink-TWILIO_AUTH_TOKEN`
    7. `vitalink-TWILIO_VERIFY_SERVICE_SID`
    8. `vitalink-REDIS_URL`
    9. `vitalink-CORS_ALLOWED_ORIGINS`
- Created all 9 secrets in Secret Manager, bound `roles/secretmanager.secretAccessor` to `vitalink-runtime` on each secret, and deleted the temporary uploaded `.env` file from Cloud Shell.

### Phase 5 — GitHub trigger and first live Cloud Run deployment (2026-12-24)

- Connected `SuryaNarayanaa/vitalink_ip_lab` (GitHub App, 1st-gen) in Cloud Build (`europe-west1`).
- Created trigger `vitalink-main` via `bash deploy/gcp/trigger.sh` using `vitalink-build`.
- Fixed two Cloud Build / Cloud Run deployment issues in `deploy/gcp/release.sh`:
  - **Commit `9b9bd2e`:** fell back to `gcloud`'s bundled Python (`gcloud info --format='value(basic.python_location)'`) when `python3` is not on `PATH` inside `cloud-sdk:slim`.
  - **Commit `ec6847d`:** placed `--quiet` before the first `--container` flag for multi-container `gcloud run deploy`.
- Added missing version `1` to `vitalink-MONGO_URI` and triggered a fresh `vitalink-main` build.
- **Deployment succeeded:** revision `vitalink-api-00002-clj` deployed and serving 100% of traffic at `https://vitalink-api-5hnsssdjga-ew.a.run.app` (`max-instances=3`, `min-instances=0`, `--no-cpu-throttling`, `api` container 1 GiB RAM / port 3000 + `collector` `cloud-run-gmp-sidecar:1.2.0` container).
- **Live verification (`bash deploy/gcp/verify.sh`) passed:**
  - `vitalink-runtime` SA attached.
  - Both `api` and `collector` containers ready.
  - Authenticated `GET /health/live` and `GET /health/ready` returned HTTP `200`.
  - Authenticated `GET /metrics` returned HTTP `404` on public ingress (loopback isolation confirmed).

### Phase 6 — Full-stack GCP expansion: Firestore, Flutter Web SA, and Memorystore Redis (2026-12-28 to 2026-12-30)

Goal: prepare GCP-native replacements for MongoDB Atlas (Cloud Firestore Enterprise MongoDB-compatible), Vercel (Flutter Web on Cloud Run), and external Redis (Memorystore for Redis), while keeping a single `main` branch capable of deploying to both Vercel+Render and All-GCP via environment configuration.

- **Run 1 (`vitalink-gcp-full-stack-setup.txt`, 2026-12-29):**
  - Enabled `firestore.googleapis.com` and created Cloud Firestore Enterprise database `vitalink` in `eur3` (`mongodbCompatibleDataAccessMode: DATA_ACCESS_MODE_ENABLED`, `uid: ea5ffc41-7c00-4a96-b8bf-6db9f70020b7`, `freeTier: true` — note: GCP automatically applies the first-database free tier allowance before scaling pay-as-you-go with no hard cap).
  - Script stopped after Step 1 due to pasted interactive `read` prompts (see Error 7 below).
- **Run 2 (prompt-free finish-up block, 2026-12-30):**
  - Granted `roles/datastore.user` to `vitalink-runtime` and `roles/datastore.user` + `roles/datastore.indexAdmin` to `$DEPLOYER_EMAIL`.
  - Created zero-privilege `vitalink-web` service account and granted `roles/iam.serviceAccountUser` on it to `$DEPLOYER_EMAIL` and `vitalink-build`.
  - Enabled `compute.googleapis.com`, `servicenetworking.googleapis.com`, and `redis.googleapis.com`.
  - Granted `roles/redis.viewer` to `$DEPLOYER_EMAIL` and `roles/compute.networkUser` to both `$DEPLOYER_EMAIL` and `vitalink-build`.
  - Memorystore Redis creation failed because Private Service Access had no usable allocated range (see Error 8 below).
- **Developer Cloud Shell verification (2026-12-30):**
  - Confirmed Firestore describe + `MONGODB-OIDC` URI:
    `mongodb://ea5ffc41-7c00-4a96-b8bf-6db9f70020b7.eur3.firestore.goog:443/vitalink?tls=true&authMechanism=MONGODB-OIDC&authMechanismProperties=ENVIRONMENT:gcp,TOKEN_RESOURCE:FIRESTORE`
  - Confirmed `vitalink-web@gen-lang-client-0346067430.iam.gserviceaccount.com` exists.
  - Diagnosed Redis failure directly via `gcloud logging read` without needing owner console screenshots.
- **Run 3 (1-line Memorystore Redis retry, 2026-12-30):**
  - Provided single-command retry using `--connect-mode=direct-peering` on the `default` VPC:
    ```bash
    gcloud redis instances create vitalink-redis \
      --project=gen-lang-client-0346067430 \
      --region=europe-west1 \
      --tier=basic --size=1 --redis-version=redis_7_2 \
      --network=default --connect-mode=direct-peering --quiet
    ```
  - **Verified `READY` from developer Cloud Shell (2026-12-30):** `vitalink-redis` (`BASIC`, `1 GiB`, `REDIS_7_2`, `DIRECT_PEERING`) is live at `redis://<private-host>:6379`.

### Phase 7 - Redis release preparation on Windows (2026-12-30)

1. No local Cloud CLI or authenticated browser automation session was available. Installed Google Cloud SDK 596.0.2 under the current user's local application data directory, verified the [archive SHA-256](https://docs.cloud.google.com/sdk/docs/downloads-versioned-archives), and added the SDK bin directory to the user PATH. Windows tar could not create six symlinks in bundled gsutil documentation and test fixtures. Copied the corresponding archive targets and verified the CLI. Used browser-based `gcloud auth login` with the developer account. No service account key was generated.
2. Rechecked the deployment using the commands below. The serving revision was `vitalink-api-00002-clj` (corrected a transcription error). All nine secrets used version 1. Unauthenticated readiness returned 403. Authenticated live and ready probes returned 200 and metrics returned 404.
3. Checked Redis state, network, port, direct peering, transit encryption and the regional default subnet. Redis was READY. Transit encryption was disabled and AUTH was not enabled. The default subnet was `10.132.0.0/20`.
4. After confirming version 1 was the only Redis version, added the verified endpoint over stdin with no trailing newline. Confirmed both versions enabled. The previous revision remains pinned to v1.
5. Updated the release, verification and server startup checks. See [ADR-0021](../decisions/0021-cloud-run-memorystore.md) and the [cutover procedure](gcp-deployment-manual.md#memorystore-cutover-and-rollback). Render and Vercel retain their previous configuration.
6. Commit `0e4a739` triggered build `bce3ad7d-0d90-4c68-8142-c021a8f582b0`. Revision `vitalink-api-00003-b5x` received 100% of traffic. The API logged `redis.startup_ping_passed` at 07:00:06 UTC. Verified Redis v2, MongoDB v1, the default network and subnet, and private-ranges-only egress. Both health endpoints returned 200, metrics 404 and the session endpoint 401 without an application token.

### Phase 8 - Separate GCP web build (2026-12-30)

Built the Flutter web release locally using the Cloud Run API origin. Found stale local dotfiles in the ignored output. The cloud build uses a fresh checkout and copies only selected static assets. Created the `vitalink-web-main` trigger under the existing build account. Windows command processing removed the leading caret from the branch pattern and the CLI update returned INVALID_ARGUMENT. Reapplied the trigger via the Cloud Build API and verified `^main$`. Use the [Cloud Shell procedure](gcp-deployment-manual.md#cloud-run-web-service) to reproduce it.

Commit `2a13dc1` triggered build `1fcfcc89-e047-4141-bb8e-4c3cc7ceee74`. It verified the SDK checksum, built the locked Flutter release, pushed the Nginx image and deployed `vitalink-web-00001-jfj`. The private website served the root, bootstrap and JavaScript bundle with 200 and rejected `/vercel.json` with 404.

Cloud Run advertised two web origins. PowerShell treated a JSON array as a nested value, so an exact set comparison rejected CORS version 2 before deployment. Version 3 preserved the four prior origins and added both service URLs. Verified all six entries and disabled the unused v2. Keep v1 for rollback. Always compare each entry, not just the total.

The independent Vercel bundle contained the Render origin and no Cloud Run hostname. The Vercel `/api/v1` rewrite returned HTTP 200 with JSON. No Vercel dashboard or Render settings were changed. The two deployments share source code and select endpoints at build or deployment time.

### Firestore compatibility check during the web build

The [synthetic Firestore test](../reference/gcp-database-storage-research.md#live-firestore-compatibility-test-2026-12-30) authenticated after configuring the exact OIDC host, verified a join and rollback, and reproduced three unsupported partial indexes. The cleanup request timed out but a fresh connection confirmed the temporary collection was gone. The web rollout kept `vitalink-MONGO_URI` at version 1 until the separate demo preparation below. The Phase 6 connection string is a historical setup output and lacks the load-balancing and retry settings used in the test.

### Phase 9 - CORS release and public invocation (2026-12-30)

Commit `7f930ad` triggered build `1df6d042-05dd-4c44-953f-45f260a8d7fd`. Verified API revision `vitalink-api-00004-pcz` with Redis v2, CORS v3 and MongoDB v1. The Redis startup PONG was logged at 07:14:33 UTC. Checked private health, session rejection, login preflight and metrics isolation. After approval, granted `roles/run.invoker` to `allUsers` separately on the API and web services. The application still checks authentication on protected endpoints. No project-wide role was added.

| Check | Result |
| --- | --- |
| API / web traffic | 100% to `vitalink-api-00004-pcz` and 100% to `vitalink-web-00001-jfj` |
| Web origins | [Service URL](https://vitalink-web-5hnsssdjga-ew.a.run.app) and [regional URL](https://vitalink-web-455291217215.europe-west1.run.app) |
| Both web origins | Root, bootstrap and main bundle 200, compiled API origin present, Vercel config 404 |
| API probes | Live and ready 200, metrics 404, session without application credentials 401 |
| Login preflight | 204 for both web origins with exact allow-origin, 403 for an unrelated origin |
| Remaining acceptance | Browser sign-in, role-specific workflows, multi-instance coordination and clinical file safety |

Run [the web verification command](gcp-deployment-manual.md#cloud-run-web-service) after future releases. To restore private invocation, remove the service-level public bindings. Rolling back a revision alone does not revert IAM.

### Windows operator notes

Use a new terminal after installing the SDK. Run `gcloud.cmd auth list` and confirm the intended account. Pass the project and region explicitly. In Git Bash, use jq and gcloud with LF output (strip Windows carriage returns from tokens and URLs). Do not globally disable MSYS path conversion because curl needs to resolve `/dev/null`. The corrected Git Bash run of `deploy/gcp/verify.sh` passed against the Redis revision.

### Phase 10 - Fresh GCP demo database (2026-12-30)

The operator chose an independent synthetic dataset. No Atlas data or accounts were copied, no synchronization was added and Render keeps its existing configuration. Follow [the fresh database runbook](../data/schema-evolution.md#fresh-firestore-demo) and [ADR-0023](../decisions/0023-firestore-demo.md).

1. Probed sparse unique indexes, duplicate-key handling (11000), aggregation pipeline updates, array filters, upserts and TTL support. Removed the temporary collections.
2. Added sparse unique fields for active configuration, monthly invoices and pending MFA. Provisioned 71 declared indexes. The initial inventory check expected the empty unindexed `appproperties` collection to be listed. Firestore omitted it. Changed verification to check the declared indexes on indexed models, including retention and the refresh history multikey option. The resulting startup check passed.
3. A temporary Cloud Run job using the API image and `vitalink-runtime` successfully connected with OIDC, read configuration and listed indexes. Execution `vitalink-db-probe-125611-2v9zz` completed and the job was deleted. No service account key was created.
4. The first race fixture omitted mandatory MFA attempt and version fields. Corrected the fixture and reran all three races. Each produced exactly one winner. Verified deactivation, invoice upserts, missing periods, separate tenants, MFA consumption, re-opening, locking and cancellation. Verified cleanup of the test IDs.
5. Seeded one hospital, three profiles and users, administrator policies and configuration in one transaction. Kept the random credentials outside the repository. Exercised the API against Firestore locally with both non-admin accounts. Login, session checks, doctor profile, assigned roster, patient home, token refresh, stale-token rejection and logout passed.
6. Created and byte-checked `vitalink-MONGO_URI` version 2. Retained version 1 and revision `vitalink-api-00004-pcz` for rollback. Restoring that revision reconnects the old dataset, so coordinate any rollback and do not split database traffic.
7. Commit `2be3503` triggered Cloud Build `85ca53d1-d879-4c01-a1ea-67bb14dd5e01` (`vitalink-main`, finished `SUCCESS` at `2026-12-30T07:44:13Z`), deploying revision `vitalink-api-00005-7jf` with 100% traffic, `vitalink-runtime` SA, `api` + `collector` containers, Direct VPC egress (`private-ranges-only` on `default`/`default`), `vitalink-MONGO_URI` v2, `vitalink-REDIS_URL` v2, and `vitalink-CORS_ALLOWED_ORIGINS` v3.
8. Verified `vitalink-api-00005-7jf` startup logs at `07:44:02Z`: `redis.startup_ping_passed {"attempt":1}`, `firestore.indexes_verified`, `MongoDB Connected: ea5ffc41-7c00-4a96-b8bf-6db9f70020b7.eur3.firestore.goog`, scheduler and notification worker start, `/health/ready` startup probe success (`07:44:07Z`), and `run-gmp-sidecar` 1.2.0 ready (`07:44:09Z`). Observed non-fatal BullMQ warning `Eviction policy is volatile-lru. It should be "noeviction"` on Memorystore Redis (recorded for future Redis policy tuning).
9. Verified live HTTP endpoints: `GET /health/ready` returned HTTP 200 (`database.connected=true`, `notification_worker.started=true`, `configuration.ready=true`), `python scripts/gcp/verify_web.py` passed all 10 checks on both Cloud Run web origins, `node scripts/gcp/firestore-smoke.cjs <local-demo-file> --live` passed all 17 authenticated `DEMODOCTOR` and `DEMOPATIENT` requests (login, profile, assigned roster, patient home, token refresh, stale-token 401, logout, post-logout 401) against `https://vitalink-api-5hnsssdjga-ew.a.run.app`, and `https://vitalinkwebapp.vercel.app/api/v1` remained HTTP 200.

## Errors encountered and resolutions

| # | Phase | Error message / symptom | Root cause | Resolution | Prevention for future work |
| --- | --- | --- | --- | --- | --- |
| 1 | Phase 2 | Developer account lacked permissions for Secret Manager, `iamcredentials`, bucket soft-delete clear, and creating separated SAs | Phase 1 script only granted base `run.developer`, `cloudbuild.builds.editor`, `artifactregistry.admin`, and `storage.objectUser` | Project owner ran `vitalink-gcp-followup-setup.txt` granting scoped `secretmanager.admin`, `run.admin`, `cloudbuild.connectionAdmin`, bucket-only `storage.admin`, and creating `vitalink-build` / `vitalink-runtime` | Run `deploy/gcp/owner-setup.sh` or the consolidated follow-up bootstrap once per new GCP project |
| 2 | Phase 5 | Cloud Build Console UI trigger form could not load the Service Account dropdown | Developer account has `roles/iam.serviceAccountUser` on specific SAs, not project-wide `iam.serviceAccounts.list` | Cancelled the Console trigger form after connecting GitHub and created the trigger via CLI (`bash deploy/gcp/trigger.sh`) with explicit `--service-account` | Always create/update triggers via `deploy/gcp/trigger.sh` instead of the Console dropdown |
| 3 | Phase 5 | `FAILED_PRECONDITION: Repository mapping does not exist` when running `deploy/gcp/trigger.sh` | GitHub App repository connection in `europe-west1` had not been saved before cancelling the Console form | Completed the **Connect repository** step in `europe-west1`, then re-ran `bash deploy/gcp/trigger.sh` | Verify the repository appears under Cloud Build Repositories in `europe-west1` before running `trigger.sh` |
| 4 | Phase 5 | `python3: command not found` during Cloud Build step 2 (`deploy/gcp/release.sh`) on build `defec63a-de0c-4894-967d-1b07d0a383ef` | `gcr.io/google.com/cloudsdktool/cloud-sdk:slim` ships `gcloud`'s bundled Python rather than `python3` on `PATH` | Commit `9b9bd2e`: resolved Python with `command -v python3 \|\| gcloud info --format='value(basic.python_location)'` | Never assume `python3` is on `PATH` inside `cloud-sdk:slim` build steps |
| 5 | Phase 5 | `ERROR: (gcloud.run.deploy) unrecognized arguments: --quiet` during Cloud Build step 2 | In multi-container `gcloud run deploy`, global flags placed after `--container=...` are rejected | Commit `ec6847d`: moved `--quiet` before the first `--container=api` flag in `deploy/gcp/release.sh` | Always place service-level and global `gcloud run deploy` flags before the first `--container` block |
| 6 | Phase 5 | `Secret projects/455291217215/secrets/vitalink-MONGO_URI/versions/1 was not found` during Cloud Run revision creation | An earlier partial run created the empty `vitalink-MONGO_URI` secret shell with `<NO VERSIONS>`; the bulk script checked `secrets describe`, saw `Already exists`, and skipped adding version `1` | Audited all 9 secrets with `gcloud secrets versions list`, then added version `1` via `gcloud secrets versions add vitalink-MONGO_URI --data-file=-` | Secret bootstrap scripts must verify enabled version `1` exists, not just that the secret resource exists |
| 7 | Phase 6 | `vitalink-gcp-full-stack-setup.txt` finished Step 1 (Firestore DB) and stopped without prompting or running Steps 2–3 (`PERMISSION_DENIED` on Firestore describe, `NOT_FOUND` on `vitalink-web`) | Pasting a multi-section bash script with interactive `read` prompts directly into Cloud Shell causes `read` to consume pasted lines or terminate early | Sent a single prompt-free finish-up bash block for IAM, `vitalink-web`, and Redis | For owner Cloud Shell scripts, either upload as a `.sh` file and run `bash script.sh` or avoid interactive `read` prompts in pasteable snippets |
| 8 | Phase 6 | `Allocated IP range 'google-managed-services-default' not found in network` (`FLOW_SN_PF_ALLOCATED_RANGE_NOT_IN_NETWORK`), followed by `FAILED_PRECONDITION: Google private service access is not enabled` on `gcloud redis instances create` | Service Networking could not find the named allocation on the network. The logs do not establish why it was missing. | Retried with direct peering and verified READY | Check the allocation before connecting Private Service Access or use direct peering on this network |

## Current state and remaining work

### Completed and verified

- `vitalink-api` Cloud Run service live at `https://vitalink-api-5hnsssdjga-ew.a.run.app` (revision `vitalink-api-00005-7jf`) with `vitalink-runtime` SA, 9 pinned Secret Manager secrets (`MONGO_URI` v2 Firestore, `REDIS_URL` v2 Memorystore, `CORS_ALLOWED_ORIGINS` v3), Direct VPC egress (`default`/`default`, `private-ranges-only`), private GCS bucket (`softDeletePolicy = 0`), and loopback Managed Prometheus sidecar.
- Automated GitHub → Cloud Build → Artifact Registry → Cloud Run CI/CD triggers `vitalink-main` and `vitalink-web-main` active on `main`.
- Cloud Firestore Enterprise (MongoDB-compatible) database `vitalink` live in `eur3` with 71 verified indexes, `firestore.indexes_verified` startup check, and live `DEMODOCTOR` / `DEMOPATIENT` API smoke checks passed (`scripts/gcp/firestore-smoke.cjs --live`).
- Flutter Web revision `vitalink-web-00001-jfj` serves the GCP build using the dedicated `vitalink-web` service account; both Cloud Run web origins passed all 10 `scripts/gcp/verify_web.py` checks against `vitalink-api-00005-7jf`.
- Parallel Vercel + Render deployment preserved on the same `main` branch (`https://vitalinkwebapp.vercel.app/api/v1` returned HTTP 200).
- VPC egress (`roles/compute.networkUser`) and Redis inspection (`roles/redis.viewer`) IAM roles granted.
- Memorystore for Redis (`vitalink-redis`, `europe-west1`, Basic 1 GiB, Redis 7.2, `DIRECT_PEERING`) verified **`READY`** and live (`redis.startup_ping_passed` on `vitalink-api-00005-7jf`).

### Pending verification or implementation

1. **Exercise Redis coordination and tune eviction policy:** test multi-instance coordination with synthetic data and review changing Memorystore `maxmemory-policy` from `volatile-lru` to `noeviction` for BullMQ queues.
2. **Check signed-in browser and admin workflows:** verify interactive Flutter Web rendering and role workflows (including `DEMOADMIN` authenticator enrollment and password change) in a browser session.
3. **Production readiness & observability tuning:** evaluate `--min-instances=1` to eliminate cold-start latency and keep background schedulers warm, configure an HTTPS malware scanner so `MALWARE_SCAN_ENABLED=true` can be re-enabled, verify live GCS signed upload/download/purge acceptance, and host Grafana with `deploy/gcp/grafana.json`.

## Reusable developer verification commands

Run these read-only commands in Google Cloud Shell using the developer account. Set `DEPLOYER_EMAIL` to its email address when following the setup history.

```bash
PROJECT_ID="gen-lang-client-0346067430"
REGION="europe-west1"

# 1. Verify Cloud Run service, sidecar, /health/live, /health/ready, and /metrics=404
cd ~/vitalink_ip_lab && bash deploy/gcp/verify.sh

# 2. Verify all 9 pinned Secret Manager versions (never prints secret values)
while read -r key version; do
  secret="vitalink-$key"
  vers=$(gcloud secrets versions list "$secret" --project="$PROJECT_ID" \
    --format="value(name.basename(),state)" 2>&1 | tr '\n' ' ')
  echo "$secret (pinned=$version): ${vers:-<NO VERSIONS>}"
done < ~/vitalink_ip_lab/deploy/gcp/secrets.txt

# 3. Verify Firestore Enterprise DB, Flutter Web SA, and Memorystore Redis
gcloud firestore databases describe --project="$PROJECT_ID" --database=vitalink \
  --format='value(name,uid,locationId,mongodbCompatibleDataAccessMode)'
gcloud iam service-accounts describe "vitalink-web@${PROJECT_ID}.iam.gserviceaccount.com" \
  --project="$PROJECT_ID" --format='value(email)'
gcloud redis instances describe vitalink-redis --region="$REGION" --project="$PROJECT_ID" \
  --format='value(state,host,port)'

# 4. Inspect recent GCP audit errors (Redis / VPC / Service Networking)
gcloud logging read \
  'protoPayload.serviceName=("redis.googleapis.com" OR "servicenetworking.googleapis.com" OR "compute.googleapis.com") AND protoPayload.status.code!=0' \
  --project="$PROJECT_ID" --limit=10 \
  --format='table(timestamp,protoPayload.methodName,protoPayload.status.message)'
```

## Related documentation

- [GCP deployment manual](gcp-deployment-manual.md)
- [GCP Docker image tutorial](gcp-docker-image-tutorial.md)
- [ADR-0017: GCP Cloud Run, GCS, and Managed Prometheus sidecar](../decisions/0017-gcp-cloud-run-gcs-and-prometheus-sidecar.md)
- [GCP database and storage research](../reference/gcp-database-storage-research.md)
- [Open questions and assumptions](../reference/open-questions.md)
