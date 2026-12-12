#!/usr/bin/env bash
# Run on a machine with Flutter after public API ingress (or its gateway) is enabled.
# Accept the Cloud Run origin printed by verify.sh.
set -euo pipefail
origin=${1:?Cloud Run HTTPS origin required}
[[ "$origin" =~ ^https://vitalink-api-[a-z0-9.-]+\.run\.app$ ]] || exit 2
curl --fail --silent --show-error "$origin/health/ready" >/dev/null
cd frontend
flutter build web --release --dart-define="API_BASE_URL=$origin" --dart-define=API_PATH_PREFIX=/api/v1
