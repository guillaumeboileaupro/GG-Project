#!/usr/bin/env bash
set -euo pipefail
cd personal-cloud-infra
git stash apply stash@{0}
git status --porcelain