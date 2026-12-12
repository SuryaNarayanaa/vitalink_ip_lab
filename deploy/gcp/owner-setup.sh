#!/usr/bin/env bash
# Run from the repository root as project owner after provisioning secret versions.
set -euo pipefail
project=gen-lang-client-0346067430
region=europe-west1
bucket=gs://vitalink-$project-files
runtime=vitalink-runtime@$project.iam.gserviceaccount.com
builder=vitalink-build@$project.iam.gserviceaccount.com
operator=user:thangarajsurya001@gmail.com
cloud() { gcloud --project="$project" "$@"; }

cloud storage buckets describe "$bucket" --raw --format=json | python3 deploy/gcp/check_bucket.py
while read -r key version; do
  state=$(cloud secrets versions describe "$version" --secret="vitalink-$key" --format='value(state)')
  [[ "$state" == ENABLED ]] || { echo "$key version $version unavailable"; exit 1; }
done < deploy/gcp/secrets.txt
read -rp "Type SETUP to create resources and grant access in $project: " confirm
[[ "$confirm" == SETUP ]] || exit 1
cloud services enable iamcredentials.googleapis.com
for identity in "$builder" "$runtime"; do
  cloud iam service-accounts describe "$identity" >/dev/null 2>&1 ||
    cloud iam service-accounts create "${identity%@*}"
done
cloud artifacts repositories describe vitalink --location="$region" >/dev/null 2>&1 ||
  cloud artifacts repositories create vitalink --location="$region" --repository-format=docker

grant_project() {
  cloud projects add-iam-policy-binding "$project" --member="serviceAccount:$1" --role="roles/$2" --condition=None >/dev/null
}
grant_project "$builder" run.developer
grant_project "$builder" logging.logWriter
grant_project "$runtime" monitoring.metricWriter
grant_project "$runtime" logging.logWriter
cloud artifacts repositories add-iam-policy-binding vitalink --location="$region" \
  --member="serviceAccount:$builder" --role=roles/artifactregistry.writer >/dev/null
cloud iam service-accounts add-iam-policy-binding "$runtime" \
  --member="serviceAccount:$builder" --role=roles/iam.serviceAccountUser >/dev/null
cloud iam service-accounts add-iam-policy-binding "$builder" \
  --member="$operator" --role=roles/iam.serviceAccountUser >/dev/null

for spec in vitalinkSign:iam.serviceAccounts.signBlob vitalinkInspect:storage.buckets.get; do
  role=${spec%:*}
  permission=${spec#*:}
  cloud iam roles describe "$role" >/dev/null 2>&1 ||
    cloud iam roles create "$role" --title="$role" --permissions="$permission" --stage=GA
  [[ "$(cloud iam roles describe "$role" --format='value(includedPermissions)')" == "$permission" ]] || exit 1
done
cloud iam service-accounts add-iam-policy-binding "$runtime" --member="serviceAccount:$runtime" \
  --role="projects/$project/roles/vitalinkSign" >/dev/null
for identity in "$builder" "$runtime"; do
  cloud storage buckets add-iam-policy-binding "$bucket" --member="serviceAccount:$identity" \
    --role="projects/$project/roles/vitalinkInspect" >/dev/null
done
cloud storage buckets add-iam-policy-binding "$bucket" --member="serviceAccount:$runtime" \
  --role=roles/storage.objectUser >/dev/null
while read -r key version; do
  cloud secrets add-iam-policy-binding "vitalink-$key" --member="serviceAccount:$runtime" \
    --role=roles/secretmanager.secretAccessor >/dev/null
done < deploy/gcp/secrets.txt
