#!/usr/bin/env bash
set -euo pipefail
TARGETS=(GG-Infra GG-Shared)
for d in "${TARGETS[@]}"; do
  echo "===== $d ====="
  (cd "$d" && git stash list) || true
done