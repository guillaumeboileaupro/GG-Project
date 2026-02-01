#!/usr/bin/env bash
set -euo pipefail
SUBMODULES=(personal-cloud-api personal-cloud-front personal-cloud-infra personal-cloud-shared)

git pull --ff-only
git submodule sync -- "${SUBMODULES[@]}"
git submodule update --init "${SUBMODULES[@]}"
for sm in "${SUBMODULES[@]}"; do
  (cd "$sm" && git fetch --all --prune)
done