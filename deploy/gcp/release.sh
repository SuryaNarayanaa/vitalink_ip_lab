#!/usr/bin/env bash
set -euo pipefail
project=${1:?project}
[[ "$project" == gen-lang-client-0346067430 ]] || exit 2
region=europe-west1
bucket=vitalink-$project-files
runtime=vitalink-runtime@$project.iam.gserviceaccount.com
image=$region-docker.pkg.dev/$project/vitalink/api:${2:?build ID}

# Reject a retention mismatch before accepting clinical uploads.
gcloud storage buckets describe "gs://$bucket" --project="$project" --raw --format=json |
  python3 deploy/gcp/check_bucket.py

# Version pins are reviewed with each release. Values never enter the build.
secrets=()
while read -r key version; do
  secrets+=("$key=vitalink-$key:$version")
done < deploy/gcp/secrets.txt
secret_map=$(IFS=,; echo "${secrets[*]}")

gcloud run deploy vitalink-api --project="$project" --region="$region" \
  --service-account="$runtime" --no-cpu-throttling --max-instances=3 \
  --container=api --image="$image" --port=3000 --memory=1Gi \
  --startup-probe='httpGet.path=/health/ready,httpGet.port=3000,periodSeconds=5,timeoutSeconds=4,failureThreshold=36' \
  --set-env-vars="GCS_BUCKET=$bucket,METRICS_ENABLED=true,MALWARE_SCAN_ENABLED=true,FCM_ENABLED=false" \
  --set-secrets="$secret_map" \
  --container=collector --depends-on=api \
  --image=us-docker.pkg.dev/cloud-ops-agents-artifacts/cloud-run-gmp-sidecar/cloud-run-gmp-sidecar:1.2.0 \
  --quiet
