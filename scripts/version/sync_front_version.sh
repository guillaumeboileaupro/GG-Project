#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FRONT_DIR="${ROOT_DIR}/personal-cloud-front"

count() {
  git -C "$1" rev-list --count HEAD
}

short_sha() {
  git -C "$1" rev-parse --short HEAD
}

x="$(count "${ROOT_DIR}")"
y="$(count "${ROOT_DIR}/personal-cloud-api")"
z="$(count "${ROOT_DIR}/personal-cloud-infra")"
u="$(count "${ROOT_DIR}/personal-cloud-shared")"
front_count="$(count "${FRONT_DIR}")"
front_sha="$(short_sha "${FRONT_DIR}")"

version="v${x}.${y}.${z}.${u}"
commit="c${front_count}-${front_sha}"

for file in \
  "${FRONT_DIR}/src/environments/environment.ts" \
  "${FRONT_DIR}/src/environments/environment.prod.ts"
do
  perl -0pi -e 's/appVersion:\s*"[^"]*"/appVersion: "'"${version}"'"/g; s/appCommit:\s*"[^"]*"/appCommit: "'"${commit}"'"/g' "$file"
done

echo "Updated front version: ${version} (${commit})"
