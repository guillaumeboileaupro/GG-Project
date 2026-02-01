#!/usr/bin/env bash
set -euo pipefail

TARGETS=(personal-cloud-infra personal-cloud-shared)

for d in "${TARGETS[@]}"; do
  echo "===== $d ====="
  (cd "$d" && \
    if [ -n "$(git status --porcelain)" ]; then
      git stash push -u -m "WIP auto-stash before make git-sync"
    else
      echo "clean"
    fi
  )
done
