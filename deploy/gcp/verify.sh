#!/usr/bin/env bash
set -euo pipefail
project=gen-lang-client-0346067430
runtime=${RUNTIME_SA:-vitalink-runtime@$project.iam.gserviceaccount.com}
service=$(gcloud run services describe vitalink-api --project="$project" --region=europe-west1 --format=json)
origin=$(jq -er '.status.url' <<< "$service")
jq -e --arg runtime "$runtime" '
  .spec.template.spec.serviceAccountName == $runtime and
  .status.latestReadyRevisionName == .status.latestCreatedRevisionName and
  (.status.latestReadyRevisionName as $ready |
    any(.status.traffic[]; .revisionName == $ready and .percent == 100)) and
  (.spec.template.spec.containers | map(.name) | sort) == ["api","collector"]
' <<< "$service" >/dev/null
if [[ "${USE_SECRET_MANAGER:-true}" == true ]]; then
  version=$(awk '$1 == "REDIS_URL" {print $2}' deploy/gcp/secrets.txt)
  jq -e --arg version "$version" '
    .spec.template.metadata.annotations as $a |
    (.spec.template.spec.containers[] | select(.name == "api").env) as $env |
    $a["run.googleapis.com/vpc-access-egress"] == "private-ranges-only" and
    ($a["run.googleapis.com/network-interfaces"] | fromjson |
      any(.[]; (.network | split("/") | last) == "default" and
               (.subnetwork | split("/") | last) == "default")) and
    any($env[]; .name == "REDIS_REQUIRED_ON_STARTUP" and .value == "true") and
    any($env[]; .name == "REDIS_URL" and .valueFrom.secretKeyRef.name == "vitalink-REDIS_URL" and
      .valueFrom.secretKeyRef.key == $version)
  ' <<< "$service" >/dev/null || { echo "Unexpected Redis pin or Direct VPC configuration" >&2; exit 1; }
  echo "Direct VPC egress and Redis version $version verified"
fi
echo "$origin"
token=$(gcloud auth print-identity-token)
for path in health/live health/ready; do
  curl -fsS -H "Authorization: Bearer $token" "$origin/$path" >/dev/null
  echo "$path passed"
done
code=$(curl -sS -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $token" "$origin/metrics")
[[ "$code" == 404 ]] || { echo "Unexpected ingress /metrics status $code"; exit 1; }
