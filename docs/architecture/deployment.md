# Deployment architecture

## Standalone backend with MongoDB Atlas

`backend/compose.yaml` defines one backend container built from `backend/Dockerfile` and one `redis:7-alpine` container. The backend reads the ignored `backend/.env.docker` at runtime, binds host localhost port 3000 (or `BACKEND_HOST_PORT`) to container port 3000, and connects to MongoDB Atlas through `MONGO_URI`. Compose overrides `REDIS_URL` with `redis://redis:6379` and starts the backend only after Redis is healthy. Redis has no published host port and persists append-only state in the `redis-data` named volume. The frontend and provider services remain outside this stack. Notification delivery defaults on in the starter configuration; FCM defaults off until credentials are provided.

The shared backend image uses Node 24 Alpine, production npm dependencies, a non-root user, direct Node startup, and a readiness healthcheck. Standalone Compose adds an init process and a 30-second graceful-stop window. Upgrading the single backend instance has downtime and no blue-green rollback slot. Follow the [backend Docker runbook](../operations/backend-docker-runbook.md) and [ADR-0012](../decisions/0012-containerized-redis-for-standalone-backend.md). An Atlas ping succeeded from the local host; actual container connectivity and rollout remain unverified.

```mermaid
flowchart LR
    Client["Separately running frontend / host client"] --> API["Backend container<br/>localhost :3000 mapping"]
    API --> Atlas["Hosted MongoDB Atlas"]
    API --> Redis["Redis container :6379<br/>no host port"]
    Redis --> Volume["redis-data named volume<br/>append-only persistence"]
```

## Checked-in GCP Cloud Run path

`deploy/gcp/` contains the checked-in Cloud Build, Cloud Run, IAM, bucket-preflight, verification, and Grafana dashboard artifacts for deploying the backend into Google Cloud Run (`europe-west1`):

- `deploy/gcp/owner-setup.sh` is the optional project-owner hardening script that verifies bucket metadata (`deploy/gcp/check_bucket.py`) and Secret Manager versions (`deploy/gcp/secrets.txt`), creates separate `vitalink-build` and `vitalink-runtime` service accounts, creates the Artifact Registry Docker repository, and grants least-privilege IAM roles (`roles/run.developer`, `roles/artifactregistry.writer`, `roles/iam.serviceAccountUser`, `roles/monitoring.metricWriter`, `roles/logging.logWriter`, `roles/storage.objectUser`, per-secret `roles/secretmanager.secretAccessor`, and minimal custom roles for `iam.serviceAccounts.signBlob` and `storage.buckets.get`).
- `deploy/gcp/cloudbuild.yaml` builds `backend/Dockerfile`, pushes to Artifact Registry, and runs `deploy/gcp/release.sh`.
- `deploy/gcp/release.sh` deploys a multi-container Cloud Run service (`vitalink-api`) with `api` on ingress port `3000` (`GCS_BUCKET`, `METRICS_ENABLED=true`, `MALWARE_SCAN_ENABLED=true`, `FCM_ENABLED=false`) and the Managed Prometheus sidecar `collector` (`cloud-run-gmp-sidecar:1.2.0`, depending on `api`'s `/health/ready` startup probe) scraping loopback `127.0.0.1:8080/metrics`. By default it uses the pre-configured project Compute Engine service account (`455291217215-compute@developer.gserviceaccount.com`) and `--update-env-vars` so sensitive runtime variables configured once on Cloud Run are preserved across automated Cloud Build deploys; setting `USE_SECRET_MANAGER=true` and `RUNTIME_SA` switches to `check_bucket.py` and Secret Manager version pins from `deploy/gcp/secrets.txt`.
- `deploy/gcp/verify.sh` checks the active revision, runtime service account, two-container layout, authenticated `/health/live` and `/health/ready`, and confirms `/metrics` returns `404` on public ingress. `deploy/gcp/build-web.sh` verifies `/health/ready` before building Flutter web against the Cloud Run origin.

```mermaid
flowchart LR
    GitHub["GitHub main branch"] --> CloudBuild["Cloud Build<br/>vitalink-build SA"]
    CloudBuild --> AR["Artifact Registry<br/>vitalink/api"]
    CloudBuild --> CloudRun["Cloud Run vitalink-api<br/>vitalink-runtime SA"]
    subgraph CloudRunPod["Cloud Run revision containers"]
        API["api container :3000<br/>loopback metrics :8080"]
        Sidecar["collector sidecar<br/>cloud-run-gmp-sidecar"]
        Sidecar -->|"localhost :8080/metrics"| API
    end
    CloudRun --> CloudRunPod
    API --> GCS["Private GCS bucket<br/>GCS_BUCKET"]
    API --> Secrets["Secret Manager<br/>pinned versions"]
    API --> External["MongoDB, Redis, Twilio, scanner"]
    Sidecar --> GMP["Cloud Monitoring<br/>Managed Prometheus"]
    Grafana["Grafana dashboard<br/>deploy/gcp/grafana.json"] -. "queries" .-> GMP
```

These scripts are checked in and locally validated, but live execution in GCP, soft-delete review, secret provisioning, and hosted Managed Prometheus/Grafana verification remain pending. See the [GCP deployment manual](../operations/gcp-deployment-manual.md) and [ADR-0017](../decisions/0017-gcp-cloud-run-gcs-and-prometheus-sidecar.md).

## Checked-in EC2/Docker design

```mermaid
flowchart LR
    Users["Flutter web/mobile clients"] --> Edge["Nginx container :80/:443 mapping"]
    Edge --> Active{"upstream.conf active slot"}
    Active --> Blue["Express API blue :3000"]
    Active -. switch .-> Green["Express API green :3000"]
    Blue --> Mongo["Configured MongoDB"]
    Green --> Mongo
    Blue --> Redis["Redis 7 persistent volume"]
    Green --> Redis
    Blue --> External["Twilio, Filebase, Firebase, payment, scanner, Loki"]
    Green --> External
```

Docker Compose defines `redis`, `app-blue`, `app-green`, and `nginx` on one bridge network. The deploy script builds the inactive application slot, waits for `/health/ready`, rewrites `upstream.conf`, validates and reloads Nginx, then stops the former active slot. Rollback performs the inverse switch after health validation.

## Health model

| Probe | Meaning | Used by |
| --- | --- | --- |
| `/` | HTTP process/API index only | Manual API inspection |
| `/health/live` | Express process is live | Manual/environment guidance |
| `/health/ready` | MongoDB, Firebase state, worker state, and required configuration are ready | Backend Dockerfile healthcheck, both Compose paths, deployment verification, runbooks |
| `/nginx-health` | Nginx process responds | Edge/load-balancer candidate |

## Transport status

The active Nginx server block listens on port 80. The HTTP-to-HTTPS redirect and TLS server block are commented templates. Docker publishes 443 and mounts a certificate directory, but those facts do not enable TLS by themselves. Production TLS termination must therefore be confirmed at Nginx or an upstream load balancer before treating the EC2 design as secure.

## Other tracked delivery paths

- `backend-cd.yml` deploys the backend to an EC2 host through SSH.
- `deploy_web.yml` publishes Flutter web to GitHub Pages.
- `frontend/vercel.json` supports Vercel static hosting and proxies `/api/*` to the Render hostname.
- The existing `vitalinkwebapp` Vercel project is connected to GitHub and tracks `main` for Production. Its dashboard builds `frontend` with Flutter 3.44.8 into `build/web`, explicitly compiling the user-selected Cloud Run API origin. See the [Vercel runbook](../operations/deployment-runbook.md#vercel-web-deployments-from-github) and [ADR-0014](../decisions/0014-vercel-github-web-deployments.md). This records web delivery configuration, not authenticated application acceptance.
- Flutter mobile source and APK CI default to or explicitly build against the same Render hostname.

No checked-in record establishes which combination is currently production. See [Inconsistencies](../reference/inconsistencies.md).

## External configuration boundary

MongoDB, object storage, Twilio, Firebase credentials, payment provider, scanner, Loki, secrets, CORS origins, and client API origin are supplied outside source. Deployment diagrams show these as dependencies, not as verified provider accounts or regions.
