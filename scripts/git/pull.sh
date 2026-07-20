#!/usr/bin/env bash
set -euo pipefail
SUBMODULES=(GG-API GG-Front GG-Infra GG-Shared)

git pull --ff-only
git submodule sync -- "${SUBMODULES[@]}"
git submodule update --init "${SUBMODULES[@]}"
for sm in "${SUBMODULES[@]}"; do
  (cd "$sm" && git fetch --all --prune)
done