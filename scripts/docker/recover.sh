#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

YES=0
RESET_DB=0
RESET_ALL=0
SERVICE=""

say() { printf "%b\n" "$*"; }

confirm() {
  if [[ "$YES" -eq 1 ]]; then
    return 0
  fi
  read -r -p "$1 [y/N] " answer
  [[ "$answer" == "y" || "$answer" == "Y" ]]
}

confirm_compose() {
  if docker compose version >/dev/null 2>&1; then
    echo "docker compose"
    return 0
  fi
  if command -v docker-compose >/dev/null 2>&1; then
    echo "docker-compose"
    return 0
  fi
  return 1
}

find_compose_file() {
  if [[ -n "${COMPOSE_FILE:-}" ]]; then
    echo "$COMPOSE_FILE"
    return 0
  fi
  if [[ -f "personal-cloud-infra/docker-compose.local.yml" ]]; then
    echo "personal-cloud-infra/docker-compose.local.yml"
    return 0
  fi
  if [[ -f "personal-cloud-infra/docker-compose.yml" ]]; then
    echo "personal-cloud-infra/docker-compose.yml"
    return 0
  fi
  if [[ -f "docker-compose.yml" ]]; then
    echo "docker-compose.yml"
    return 0
  fi
  return 1
}

for arg in "$@"; do
  case "$arg" in
    --yes) YES=1 ;;
    --reset-db) RESET_DB=1 ;;
    --reset-all) RESET_ALL=1 ;;
    --service)
      shift
      SERVICE="${1:-}"
      ;;
    --service=*)
      SERVICE="${arg#*=}"
      ;;
    *)
      say "Option inconnue: $arg"
      exit 1
      ;;
  esac
done

if ! COMPOSE_CMD=$(confirm_compose); then
  say "docker compose introuvable"
  exit 1
fi

COMPOSE_FILE_PATH=$(find_compose_file || true)
if [[ -z "$COMPOSE_FILE_PATH" ]]; then
  say "Aucun docker-compose*.yml trouve"
  exit 1
fi

say "== Docker Recover =="

set +e
bash scripts/docker/doctor.sh
DOCTOR_CODE=$?
set -e

if [[ "$DOCTOR_CODE" -eq 0 ]]; then
  say "Aucun probleme bloquant detecte."
  exit 0
fi

services=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" config --services 2>/dev/null || true)
if [[ -z "$services" ]]; then
  say "Impossible de lister les services."
  exit 1
fi

if [[ -n "$SERVICE" ]]; then
  services="$SERVICE"
fi

patterns_port='(EADDRINUSE|address already in use)'
patterns_mongo='(WiredTiger|data directory is locked|mongod\.lock)'
patterns_eacces='(Permission denied|EACCES)'
patterns_enospc='(ENOSPC|no space left on device)'
patterns_dns='(getaddrinfo|DNS)'
patterns_build='(build failed|npm ERR|yarn install|pnpm)'

handle_mongo_lock() {
  local svc="$1"
  local cid
  cid=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" ps -q "$svc" 2>/dev/null || true)
  if [[ -z "$cid" ]]; then
    return
  fi
  local vol
  vol=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/data/db"}}{{.Name}}{{end}}{{end}}' "$cid" 2>/dev/null || true)
  if [[ -z "$vol" ]]; then
    return
  fi
  say "Mongo volume: $vol"
  if [[ "$RESET_DB" -eq 1 ]]; then
    if confirm "RESET DB: supprimer le volume $vol ?"; then
      docker volume rm "$vol" || true
      return
    fi
  fi
  if confirm "Supprimer le lock mongod.lock dans le volume (safe) ?"; then
    docker run --rm -v "$vol":/data/db alpine sh -c 'rm -f /data/db/mongod.lock' || true
  fi
}

handle_eacces_data() {
  local svc="$1"
  local cid
  cid=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" ps -q "$svc" 2>/dev/null || true)
  if [[ -z "$cid" ]]; then
    return
  fi
  local vol
  vol=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/data"}}{{.Name}}{{end}}{{end}}' "$cid" 2>/dev/null || true)
  if [[ -z "$vol" ]]; then
    return
  fi
  say "Volume data: $vol"
  if confirm "Corriger les permissions (chown 1000:1000) ?"; then
    docker run --rm -v "$vol":/data alpine sh -c 'chown -R 1000:1000 /data' || true
  fi
}

for svc in $services; do
  cid=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" ps -q "$svc" 2>/dev/null || true)
  if [[ -z "$cid" ]]; then
    say "- $svc: absent"
    continue
  fi
  inspect=$(docker inspect -f '{{.State.Status}}|{{if .State.Health}}{{.State.Health.Status}}{{end}}' "$cid" 2>/dev/null || true)
  status=$(echo "$inspect" | cut -d'|' -f1)
  health=$(echo "$inspect" | cut -d'|' -f2)
  if [[ "$status" != "running" || "$health" == "unhealthy" ]]; then
    say "\n-- $svc --"
    logs=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" logs --tail=80 "$svc" 2>/dev/null || true)
    echo "$logs" | tail -n 80

    if echo "$logs" | grep -E "$patterns_port" -q; then
      say "Port occupe detecte. Action: libere le port ou change le port dans .env."
    fi
    if echo "$logs" | grep -E "$patterns_mongo" -q; then
      handle_mongo_lock "$svc"
    fi
    if echo "$logs" | grep -E "$patterns_eacces" -q; then
      handle_eacces_data "$svc"
    fi
    if echo "$logs" | grep -E "$patterns_enospc" -q; then
      say "Disque plein detecte. Action: scripts/docker/clean.sh --all"
      if [[ "$YES" -eq 1 ]]; then
        bash scripts/docker/clean.sh --all --yes || true
      fi
    fi
    if echo "$logs" | grep -E "$patterns_dns" -q; then
      say "Probleme DNS possible. Action: restart docker daemon ou config DNS (daemon.json)."
    fi
    if echo "$logs" | grep -E "$patterns_build" -q; then
      if confirm "Rebuild sans cache pour $svc ?"; then
        $COMPOSE_CMD -f "$COMPOSE_FILE_PATH" build --no-cache "$svc" || true
      fi
    fi

    if confirm "Restart service $svc ?"; then
      $COMPOSE_CMD -f "$COMPOSE_FILE_PATH" restart "$svc" || true
    fi
  fi
done

if [[ "$RESET_ALL" -eq 1 ]]; then
  if confirm "RESET ALL: supprimer volumes du projet ?"; then
    bash scripts/docker/clean.sh --project-only --prune-volumes --yes || true
  fi
fi

if confirm "Relancer stack (docker compose up -d) ?"; then
  $COMPOSE_CMD -f "$COMPOSE_FILE_PATH" up -d --build || true
fi

say "\nRe-run doctor:"
bash scripts/docker/doctor.sh || true
