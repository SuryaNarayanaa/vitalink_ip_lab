#!/usr/bin/env bash
set -euo pipefail
project=gen-lang-client-0346067430
gcloud builds triggers create github --project="$project" --region=europe-west1 \
  --name=vitalink-web-main --repo-owner=SuryaNarayanaa --repo-name=vitalink_ip_lab \
  --branch-pattern='^main$' --build-config=deploy/web/cloudbuild.yaml \
  --included-files='frontend/**,deploy/web/**' \
  --service-account="projects/$project/serviceAccounts/vitalink-build@$project.iam.gserviceaccount.com"
