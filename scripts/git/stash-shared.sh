#!/usr/bin/env bash
set -euo pipefail
cd personal-cloud-shared
git stash push -u -m "WIP shared local"
git status --porcelain
git stash list | head -5