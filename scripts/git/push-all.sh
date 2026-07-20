#!/usr/bin/env bash
set -euo pipefail
SUBMODULES=(GG-API GG-Front GG-Infra GG-Shared)

for sm in "${SUBMODULES[@]}"; do
  (cd "$sm" && [ -z "$(git status --porcelain)" ]) || { echo "DIRTY: $sm"; exit 1; }
  (cd "$sm" && git push)
done

[ -z "$(git status --porcelain)" ] || { echo "DIRTY: GG-Project"; exit 1; }
git push origin main
