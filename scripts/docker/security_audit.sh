#!/usr/bin/env bash
set -euo pipefail

PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
PREFIX="${PROJECT}_"

red() { printf '\033[0;31m%s\033[0m\n' "$*"; }
green() { printf '\033[0;32m%s\033[0m\n' "$*"; }
yellow() { printf '\033[0;33m%s\033[0m\n' "$*"; }

if ! ps_out=$(docker ps --format '{{.Names}}' 2>/tmp/security-audit.err); then
  red "Cannot query Docker daemon: $(cat /tmp/security-audit.err)"
  exit 2
fi

containers=$(printf '%s\n' "${ps_out}" | grep "^${PREFIX}" || true)
if [[ -z "${containers}" ]]; then
  yellow "No running containers found for project ${PROJECT}."
  exit 0
fi

fail=0

echo "== Security Audit (${PROJECT}) =="

for c in ${containers}; do
  user=$(docker inspect -f '{{.Config.User}}' "${c}" 2>/dev/null || true)
  if [[ -z "${user}" ]]; then
    user="(image default)"
  fi

  # Find direct docker socket mounts.
  sock_mount=$(docker inspect -f '{{range .Mounts}}{{if eq .Source "/var/run/docker.sock"}}{{.Destination}} {{end}}{{end}}' "${c}" 2>/dev/null || true)
  if [[ -n "${sock_mount}" && "${c}" != "${PREFIX}docker_proxy" && "${c}" != "${PREFIX}dozzle" ]]; then
    red "FAIL ${c}: direct docker.sock mount detected (${sock_mount})"
    fail=1
  fi

  # Root user check for internet-facing app containers.
  if [[ "${c}" =~ _api$|_worker$|_photo_ai$|_front$ ]] && [[ -z "${user}" || "${user}" == "0" || "${user}" == "root" ]]; then
    red "FAIL ${c}: running as root (${user})"
    fail=1
  fi

  mem=$(docker inspect -f '{{.HostConfig.Memory}}' "${c}" 2>/dev/null || echo 0)
  cpus=$(docker inspect -f '{{.HostConfig.NanoCpus}}' "${c}" 2>/dev/null || echo 0)
  if [[ "${c}" =~ _api$|_worker$|_photo_ai$|_front$ ]] && { [[ "${mem}" == "0" ]] || [[ "${cpus}" == "0" ]]; }; then
    red "FAIL ${c}: missing resource limits (Memory=${mem}, NanoCpus=${cpus})"
    fail=1
  fi
done

if [[ "${fail}" -eq 1 ]]; then
  red "Security audit: FAILED"
  exit 1
fi

green "Security audit: PASSED"
