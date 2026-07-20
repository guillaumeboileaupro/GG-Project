#!/usr/bin/env bash
set -euo pipefail

SUBMODULES=(GG-API GG-Front GG-Infra GG-Shared)

for d in "${SUBMODULES[@]}"; do
  echo "===== $d ====="
  (cd "$d" && git status --porcelain) || true
done