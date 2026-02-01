#!/usr/bin/env bash
set -euo pipefail
TARGETS=(personal-cloud-infra personal-cloud-shared)
for d in "${TARGETS[@]}"; do
  echo "===== $d ====="
  (cd "$d" && git stash list) || true
done