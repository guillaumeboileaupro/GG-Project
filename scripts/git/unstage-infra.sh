#!/usr/bin/env bash
set -euo pipefail
cd personal-cloud-infra
git restore --staged .
git status --porcelain