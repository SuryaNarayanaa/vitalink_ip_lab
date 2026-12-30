#!/usr/bin/env bash
set -euo pipefail
project=${1:?project}
[[ "$project" == gen-lang-client-0346067430 ]] || exit 2
region=europe-west1
bucket=vitalink-$project-files
runtime=${RUNTIME_SA:-vitalink-runtime@$project.iam.gserviceaccount.com}
image=$region-docker.pkg.dev/$project/vitalink/api:${2:?build ID}

extra_args=()
network_args=()
startup_check=false
if [[ "${USE_SECRET_MANAGER:-true}" == true ]]; then
  # Reject a retention mismatch before accepting clinical uploads.
  # cloud-sdk:slim ships bundled Python rather than system python3 on PATH.
  py="$(command -v python3 || gcloud info --format='value(basic.python_location)')"
  [[ -x "$py" ]] || { echo "ERROR: python3 not found" >&2; exit 1; }
  gcloud storage buckets describe "gs://$bucket" --project="$project" --raw --format=json |
    "$py" deploy/gcp/check_bucket.py

  # Version pins are reviewed with each release. Values never enter the build.
  secrets=()
  while read -r key version; do
    secrets+=("$key=vitalink-$key:$version")
  done < deploy/gcp/secrets.txt
  secret_map=$(IFS=,; echo "${secrets[*]}")
  extra_args+=(--set-secrets="$secret_map")
  network_args+=(--network=default --subnet=default --vpc-egress=private-ranges-only)
  startup_check=true
fi

# --update-env-vars preserves sensitive runtime variables configured once on the
# Cloud Run service (when Secret Manager is not provisioned) while still keeping
# non-secret operational flags source-controlled.
gcloud run deploy vitalink-api --project="$project" --region="$region" --quiet \
  --service-account="$runtime" --no-cpu-throttling --max-instances=3 \
  "${network_args[@]}" \
  --container=api --image="$image" --port=3000 --memory=1Gi \
  --startup-probe='httpGet.path=/health/ready,httpGet.port=3000,periodSeconds=5,timeoutSeconds=4,failureThreshold=36' \
  --update-env-vars="GCS_BUCKET=$bucket,METRICS_ENABLED=true,MALWARE_SCAN_ENABLED=false,FCM_ENABLED=false,REDIS_REQUIRED_ON_STARTUP=$startup_check" \
  "${extra_args[@]}" \
  --container=collector --depends-on=api \
  --image=us-docker.pkg.dev/cloud-ops-agents-artifacts/cloud-run-gmp-sidecar/cloud-run-gmp-sidecar:1.2.0
