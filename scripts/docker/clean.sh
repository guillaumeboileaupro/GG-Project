#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

YES=0
PROJECT_ONLY=1
PRUNE_VOLUMES=0
ALL=0
STOP=0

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
    --project-only) PROJECT_ONLY=1 ;;
    --all) ALL=1; PROJECT_ONLY=0 ;;
    --prune-volumes) PRUNE_VOLUMES=1 ;;
    --stop) STOP=1 ;;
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

say "== Clean (safe) =="

if [[ "$STOP" -eq 1 && -n "$COMPOSE_FILE_PATH" ]]; then
  say "Stopping project containers..."
  $COMPOSE_CMD -f "$COMPOSE_FILE_PATH" stop || true
fi

if [[ "$PROJECT_ONLY" -eq 1 && -n "$COMPOSE_FILE_PATH" ]]; then
  say "Cleaning stopped containers for project..."
  ids=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" ps -a -q 2>/dev/null || true)
  for id in $ids; do
    status=$(docker inspect -f '{{.State.Status}}' "$id" 2>/dev/null || true)
    if [[ "$status" != "running" && -n "$status" ]]; then
      docker rm "$id" >/dev/null 2>&1 || true
    fi
  done
else
  if confirm "Supprimer les conteneurs arretes (global) ?"; then
    docker container prune -f || true
  fi
fi

if confirm "Supprimer les images dangling ?"; then
  docker image prune -f || true
fi

if confirm "Nettoyer le cache build (docker builder prune) ?"; then
  docker builder prune -f || true
fi

if [[ "$PRUNE_VOLUMES" -eq 1 ]]; then
  if [[ "$PROJECT_ONLY" -eq 1 && -n "$COMPOSE_FILE_PATH" ]]; then
    say "Suppression volumes du projet..."
    volumes=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" config --volumes 2>/dev/null || true)
    for v in $volumes; do
      docker volume rm "$v" >/dev/null 2>&1 || true
    done
  else
    if confirm "Supprimer les volumes non utilises (global) ?"; then
      docker volume prune -f || true
    fi
  fi
fi

say "Clean termine."
