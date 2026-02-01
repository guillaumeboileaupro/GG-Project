#!/usr/bin/env bash
set -euo pipefail

SUBMODULES=(personal-cloud-api personal-cloud-front personal-cloud-infra personal-cloud-shared)

for d in "${SUBMODULES[@]}"; do
  echo "===== $d ====="
  (cd "$d" && git status --porcelain) || true
done