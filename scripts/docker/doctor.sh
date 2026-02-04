#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

RED="\033[0;31m"
YELLOW="\033[0;33m"
GREEN="\033[0;32m"
NC="\033[0m"

PROBLEMS=()
WARNINGS=()

say() { printf "%b\n" "$*"; }

add_problem() { PROBLEMS+=("$1"); }
add_warning() { WARNINGS+=("$1"); }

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
  local candidate
  candidate=$(ls -1 **/docker-compose*.yml 2>/dev/null | head -n1 || true)
  if [[ -n "$candidate" ]]; then
    echo "$candidate"
    return 0
  fi
  return 1
}

check_prereqs() {
  say "== Prerequis =="
  if ! command -v docker >/dev/null 2>&1; then
    add_problem "docker non installe"
    return
  fi
  say "docker: OK"

  if ! docker info >/dev/null 2>&1; then
    add_problem "daemon docker non demarre"
  else
    say "daemon: OK"
  fi

  if ! docker ps >/dev/null 2>&1; then
    add_warning "docker ps refuse (permissions/groupe docker ?)"
  else
    say "permissions docker: OK"
  fi

  if ! COMPOSE_CMD=$(confirm_compose); then
    add_problem "docker compose / docker-compose introuvable"
  else
    say "compose: $COMPOSE_CMD"
  fi
}

collect_info() {
  say "\n== Infos =="
  say "cwd: $ROOT_DIR"
  say "user: $(id -un)"
  say "os: $(uname -a)"
  if command -v docker >/dev/null 2>&1; then
    docker version --format '{{.Server.Version}}' 2>/dev/null | xargs -I{} echo "docker version: {}" || true
  fi
  if [[ -n "${COMPOSE_CMD:-}" ]]; then
    $COMPOSE_CMD version 2>/dev/null || true
  fi
}

check_project() {
  say "\n== Projet =="
  if ! COMPOSE_FILE_PATH=$(find_compose_file); then
    add_problem "Aucun docker-compose*.yml trouve"
    return
  fi
  say "compose file: $COMPOSE_FILE_PATH"
  local compose_dir
  compose_dir=$(dirname "$COMPOSE_FILE_PATH")
  if [[ ! -f "$compose_dir/.env" && ! -f "$ROOT_DIR/.env" ]]; then
    add_warning "Aucun .env detecte ("$compose_dir" ou racine)"
  fi
}

check_resources() {
  say "\n== Ressources =="
  df -h / || true
  local used
  used=$(df -P / | awk 'NR==2 {gsub("%", "", $5); print $5}')
  if [[ -n "$used" && "$used" -ge 90 ]]; then
    add_warning "Disque presque plein (${used}%)"
  fi
  if command -v free >/dev/null 2>&1; then
    free -h || true
  fi
}

check_ports() {
  say "\n== Ports =="
  local ports=(80 443 3000 4200 5000 3001 27017 6379 6000 8080 27018 6380)
  local conflicts=0
  for port in "${ports[@]}"; do
    local line
    line=$(ss -ltnp 2>/dev/null | awk -v p=":$port" '$4 ~ p {print}') || true
    if [[ -n "$line" ]]; then
      conflicts=1
      say "${YELLOW}PORT $port occupe:${NC} $line"
    fi
  done
  if [[ "$conflicts" -eq 0 ]]; then
    say "Ports ok"
  else
    add_warning "Conflits de ports detectes"
  fi
}

check_networks() {
  say "\n== Reseaux =="
  if ! command -v docker >/dev/null 2>&1; then
    return
  fi
  docker network ls || true
}

inspect_services() {
  if [[ -z "${COMPOSE_FILE_PATH:-}" || -z "${COMPOSE_CMD:-}" ]]; then
    return
  fi
  say "\n== Services =="
  local services
  services=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" config --services 2>/dev/null || true)
  if [[ -z "$services" ]]; then
    add_warning "Impossible de lister les services"
    return
  fi
  for svc in $services; do
    local cid
    cid=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" ps -q "$svc" 2>/dev/null || true)
    if [[ -z "$cid" ]]; then
      say "- $svc: not running"
      add_warning "Service $svc absent"
      continue
    fi
    local inspect
    inspect=$(docker inspect -f '{{.State.Status}}|{{if .State.Health}}{{.State.Health.Status}}{{end}}|{{.State.ExitCode}}' "$cid" 2>/dev/null || true)
    local status health exitcode
    status=$(echo "$inspect" | cut -d'|' -f1)
    health=$(echo "$inspect" | cut -d'|' -f2)
    exitcode=$(echo "$inspect" | cut -d'|' -f3)
    say "- $svc: status=$status health=${health:-none} exit=$exitcode"
    if [[ "$status" != "running" ]]; then
      add_problem "Service $svc non running ($status)"
    elif [[ "$health" == "unhealthy" ]]; then
      add_problem "Service $svc unhealthy"
    fi
  done
}

check_logs() {
  if [[ -z "${COMPOSE_FILE_PATH:-}" || -z "${COMPOSE_CMD:-}" ]]; then
    return
  fi
  say "\n== Logs (erreurs) =="
  local services
  services=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" config --services 2>/dev/null || true)
  if [[ -z "$services" ]]; then
    return
  fi
  local patterns='(EADDRINUSE|address already in use|WiredTiger|data directory is locked|Permission denied|EACCES|ENOSPC|getaddrinfo|unhealthy|restarting|build failed|npm ERR|ECONNREFUSED)'
  for svc in $services; do
    local cid
    cid=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" ps -q "$svc" 2>/dev/null || true)
    if [[ -z "$cid" ]]; then
      continue
    fi
    local inspect
    inspect=$(docker inspect -f '{{.State.Status}}|{{if .State.Health}}{{.State.Health.Status}}{{end}}' "$cid" 2>/dev/null || true)
    local status
    status=$(echo "$inspect" | cut -d'|' -f1)
    local health
    health=$(echo "$inspect" | cut -d'|' -f2)
    if [[ "$status" != "running" || "$health" == "unhealthy" ]]; then
      say "-- $svc (last 80) --"
      local logs
      logs=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" logs --tail=80 "$svc" 2>/dev/null || true)
      if [[ -n "$logs" ]]; then
        echo "$logs" | grep -E "$patterns" -n || true
      fi
    fi
  done
}

summary() {
  say "\n== Resume =="
  if [[ ${#PROBLEMS[@]} -gt 0 ]]; then
    say "${RED}FAIL${NC}"
  elif [[ ${#WARNINGS[@]} -gt 0 ]]; then
    say "${YELLOW}WARN${NC}"
  else
    say "${GREEN}OK${NC}"
  fi

  if [[ ${#PROBLEMS[@]} -gt 0 ]]; then
    say "\nProblemes:"; printf -- "- %s\n" "${PROBLEMS[@]}"
  fi
  if [[ ${#WARNINGS[@]} -gt 0 ]]; then
    say "\nWarnings:"; printf -- "- %s\n" "${WARNINGS[@]}"
  fi

  say "\nActions recommandees:"
  if [[ ${#PROBLEMS[@]} -gt 0 ]]; then 



    echo "- Lancer: make doctor puis make recover"
  else
    echo "- Lancer: make up ou make restart si besoin"
  fi
}

main() {
  check_prereqs
  collect_info
  check_project
  check_resources
  check_ports
  check_networks
  inspect_services
  check_logs
  summary

  if [[ ${#PROBLEMS[@]} -gt 0 ]]; then
    exit 2
  fi
  exit 0
}

main "$@"
reb
