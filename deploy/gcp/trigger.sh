#!/usr/bin/env bash
set -euo pipefail
project=gen-lang-client-0346067430
build_sa=${BUILD_SA:-455291217215-compute@developer.gserviceaccount.com}
gcloud builds triggers create github --project="$project" --region=europe-west1 \
  --name=vitalink-main --repo-owner=SuryaNarayanaa --repo-name=vitalink_ip_lab \
  --branch-pattern='^main$' --build-config=deploy/gcp/cloudbuild.yaml \
  --included-files='backend/**,deploy/gcp/**' \
  --service-account="projects/$project/serviceAccounts/$build_sa"
