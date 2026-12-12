#!/usr/bin/env bash
set -euo pipefail
project=gen-lang-client-0346067430
runtime=${RUNTIME_SA:-455291217215-compute@developer.gserviceaccount.com}
service=$(gcloud run services describe vitalink-api --project="$project" --region=europe-west1 --format=json)
origin=$(jq -er '.status.url' <<< "$service")
jq -e --arg runtime "$runtime" '
  .spec.template.spec.serviceAccountName == $runtime and
  .status.latestReadyRevisionName == .status.latestCreatedRevisionName and
  (.spec.template.spec.containers | map(.name) | sort) == ["api","collector"]
' <<< "$service" >/dev/null
echo "$origin"
token=$(gcloud auth print-identity-token)
for path in health/live health/ready; do
  curl -fsS -H "Authorization: Bearer $token" "$origin/$path" >/dev/null
  echo "$path passed"
done
code=$(curl -sS -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $token" "$origin/metrics")
[[ "$code" == 404 ]] || { echo "Unexpected ingress /metrics status $code"; exit 1; }
