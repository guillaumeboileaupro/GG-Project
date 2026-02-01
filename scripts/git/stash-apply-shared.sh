#!/usr/bin/env bash
set -euo pipefail
cd personal-cloud-shared
git stash apply stash@{0}
git status --porcelain