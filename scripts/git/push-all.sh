#!/usr/bin/env bash
set -euo pipefail
SUBMODULES=(personal-cloud-api personal-cloud-front personal-cloud-infra personal-cloud-shared)

for sm in "${SUBMODULES[@]}"; do
  (cd "$sm" && [ -z "$(git status --porcelain)" ]) || { echo "DIRTY: $sm"; exit 1; }
  (cd "$sm" && git push)
done

[ -z "$(git status --porcelain)" ] || { echo "DIRTY: GG-Project"; exit 1; }
git push origin main
