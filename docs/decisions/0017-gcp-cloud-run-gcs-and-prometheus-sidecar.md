# ADR-0017: Google Cloud Storage adapter, Cloud Run deployment scripts, and Managed Prometheus sidecar

## Status

Accepted for local implementation on 2026-12-12. Live Google Cloud provisioning, Cloud Run deployment, Managed Prometheus ingestion, and Grafana hosting remain unverified.

## Context and problem statement

VitaLink previously persisted clinical reports and profile images exclusively through an S3-compatible Filebase adapter (`backend/src/config/s3-client.ts`) and exposed no Prometheus metrics endpoint. Deploying the backend to Google Cloud Run in the target GCP project requires:

- storing new uploads in a private Google Cloud Storage (GCS) bucket without breaking reads or purges of existing `S3_COMPATIBLE` FileAsset records;
- preserving permanent patient-file purge semantics when GCS buckets default to soft delete;
- separating Cloud Build and Cloud Run service accounts and pinning Secret Manager versions; and
- exporting low-cardinality HTTP latency and status-class metrics to Google Cloud Managed Service for Prometheus without exposing `/metrics` or patient identifiers on public ingress.

## Decision drivers

- Preserve ADR-0005's tenant-scoped `FileAsset` authorization, magic-byte validation, fail-closed malware scanning, upload compensation, and irreversible patient purge invariants.
- Support both GCS-only deployments and mixed-provider rollouts (`GCS_BUCKET` plus legacy `S3_BUCKET_NAME`) without silent provider confusion.
- Prevent clinical identifiers, request paths, and query parameters from entering Prometheus labels or public scrape endpoints.
- Keep Cloud Run private by default until health and isolation checks pass, and separate build-time deployment privileges from runtime identity privileges.

## Considered options

- Replace the Filebase S3 adapter wholesale with GCS. Rejected because existing `S3_COMPATIBLE` records and local/EC2 environments would lose compatibility.
- Expose `/metrics` directly on the Express API port (`3000`). Rejected because ingress callers could reach metrics unless separately blocked at an edge proxy, and route-template labels risk accidental cardinality or path leakage.
- Share the default Compute Engine service account between Cloud Build and Cloud Run. Rejected because the runtime API container would inherit build and deployment permissions.
- Add a GCS storage branch alongside `S3_COMPATIBLE`, a loopback-only Prometheus server on `127.0.0.1:8080/metrics`, and dedicated `deploy/gcp/` automation using separated service accounts.

## Decision outcome

Chosen option: dual-provider storage routing with strict provider parity, loopback-isolated Prometheus metrics, and checked-in GCP release automation.

- **Storage routing and parity**: `FileAsset.storage_provider` adds `GCS` alongside `S3_COMPATIBLE`. When `GCS_BUCKET` is configured, new uploads use `@google-cloud/storage` v4 signed URLs (signed via the runtime service account's `iam.serviceAccounts.signBlob` permission) and record `storage_provider: 'GCS'`. `checkedBucket` in `backend/src/config/storage-provider.ts` rejects any mismatch between a record's stored `storage_provider` and the active `GCS_BUCKET`/`S3_BUCKET_NAME` configuration. In production/staging, setting `GCS_BUCKET` without `S3_BUCKET_NAME` satisfies storage readiness without Filebase keys; setting both requires Filebase credentials and distinct bucket names.
- **Purge safety**: `purgeGcsVersions` checks bucket metadata and refuses permanent purge if GCS soft delete is enabled (`retentionDurationSeconds !== 0`), deleting only exact object-name generations. `deploy/gcp/check_bucket.py` enforces project number, region (`europe-west1`), public-access prevention, uniform bucket-level access, zero soft-delete retention, no retention policy, and no default event hold before setup and before each release.
- **Isolated Prometheus metrics**: When `METRICS_ENABLED=true`, `backend/src/utils/metrics.ts` records `vitalink_http_duration_seconds` labeled solely by `status_class` (`2xx`, `4xx`, etc.) and serves `/metrics` on `127.0.0.1:8080` (failing startup if `PORT === 8080`). The Cloud Run release script deploys `cloud-run-gmp-sidecar:1.2.0` alongside the `api` container on port `3000`, so `/metrics` returns `404` on Cloud Run ingress while the sidecar scrapes localhost port `8080`.
- **CI/CD release automation and optional identity separation**: `deploy/gcp/cloudbuild.yaml`, `release.sh`, `trigger.sh`, `verify.sh`, `build-web.sh`, `secrets.txt`, and `grafana.json` automate GitHub `main` → Cloud Build → Artifact Registry → Cloud Run deploys while keeping Cloud Run private by default. By default `release.sh`, `trigger.sh`, and `verify.sh` target the project's pre-configured Compute Engine service account (`455291217215-compute@developer.gserviceaccount.com`) and use `--update-env-vars` so sensitive runtime variables set once in Cloud Run are preserved across pushes when the operator lacks Secret Manager/IAM Admin permissions. When a project owner runs `deploy/gcp/owner-setup.sh`, setting `USE_SECRET_MANAGER=true`, `RUNTIME_SA`, and `BUILD_SA` switches the same scripts to dedicated `vitalink-build`/`vitalink-runtime` identities, `check_bucket.py` preflight, and pinned Secret Manager versions.

### Consequences

- Good: ADR-0005 remains historically accurate while new uploads can move to private GCS with Workload Identity and no static storage keys.
- Good: Provider confusion and silent soft-delete retention bypasses fail closed during release preflight and runtime purge.
- Good: Prometheus scraping stays off public ingress and excludes paths, identifiers, and query strings.
- Bad: New GCS buckets enable a 7-day soft-delete policy by default, so project owners must explicitly review and disable soft delete before `check_bucket.py` and permanent purges will pass.
- Bad: Separating build and runtime identities and provisioning Secret Manager secrets require one-time owner execution in Google Cloud Shell before the automated trigger can deploy.
- Bad: `METRICS_ENABLED=true` reserves port `8080` on loopback; operators must keep the API container on port `3000`.

## Links

- [ADR-0005: Tenant-scoped file assets](0005-tenant-scoped-file-assets.md)
- [GCP deployment manual](../operations/gcp-deployment-manual.md)
- [Monitoring and logging](../operations/monitoring-and-logging.md)
- [Deployment architecture](../architecture/deployment.md)
- [Open questions](../reference/open-questions.md)
