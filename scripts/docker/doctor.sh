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
INFOS=()
STRICT_DOCTOR=0

say() { printf "%b\n" "$*"; }

add_problem() { PROBLEMS+=("$1"); }
add_warning() { WARNINGS+=("$1"); }
add_info() { INFOS+=("$1"); }

runtime_env_file() {
  if [[ -f "$ROOT_DIR/personal-cloud-infra/.env.local" ]]; then
    printf '%s\n' "$ROOT_DIR/personal-cloud-infra/.env.local"
    return 0
  fi
  if [[ -f "$ROOT_DIR/personal-cloud-infra/.env" ]]; then
    printf '%s\n' "$ROOT_DIR/personal-cloud-infra/.env"
    return 0
  fi
  return 1
}

read_runtime_env_value() {
  local key="$1"
  local env_file
  env_file="$(runtime_env_file 2>/dev/null || true)"
  if [[ -n "$env_file" && -f "$env_file" ]]; then
    grep -E "^${key}=" "$env_file" | tail -n1 | cut -d= -f2- | tr -d '"' | tr -d "'" || true
  fi
}

is_true() {
  local value
  value="$(echo "${1:-}" | tr '[:upper:]' '[:lower:]' | xargs || true)"
  [[ "$value" == "1" || "$value" == "true" || "$value" == "yes" || "$value" == "on" ]]
}

check_security_baseline() {
  say "\n== Securite (baseline) =="

  # User-level cron checks (no sudo required)
  local user_cron
  user_cron="$(crontab -l 2>/dev/null || true)"
  if echo "$user_cron" | grep -q 'make security-audit'; then
    say "cron security-audit: OK"
  else
    add_info "cron security-audit absent (run: make security-audit-cron)"
  fi

  if echo "$user_cron" | grep -q 'docker-compose.prod.yml pull'; then
    say "cron docker auto-update: OK"
  else
    add_info "cron docker auto-update absent (run: make docker-autoupdate-cron)"
  fi

  # Host hardening checks require sudo. Keep non-blocking if not available.
  if sudo -n true >/dev/null 2>&1; then
    local enabled active
    enabled="$(sudo -n systemctl is-enabled unattended-upgrades 2>/dev/null || true)"
    active="$(sudo -n systemctl is-active unattended-upgrades 2>/dev/null || true)"
    if [[ "$enabled" == "enabled" && "$active" == "active" ]]; then
      say "unattended-upgrades: OK"
    else
      add_info "unattended-upgrades non actif (run: make os-auto-updates)"
    fi

    local ufw_out
    ufw_out="$(sudo -n ufw status verbose 2>/dev/null || true)"
    if echo "$ufw_out" | grep -q "Status: active"; then
      say "ufw: active"
      if ! echo "$ufw_out" | grep -q "Default: deny (incoming)"; then
        add_info "ufw actif mais policy incoming n'est pas deny"
      fi
    else
      add_info "ufw inactif (run: make host-hardening)"
    fi

    enabled="$(sudo -n systemctl is-enabled fail2ban 2>/dev/null || true)"
    active="$(sudo -n systemctl is-active fail2ban 2>/dev/null || true)"
    if [[ "$enabled" == "enabled" && "$active" == "active" ]]; then
      say "fail2ban: active"
      local f2b
      f2b="$(sudo -n fail2ban-client status 2>/dev/null || true)"
      if ! echo "$f2b" | grep -q "sshd"; then
        add_info "fail2ban actif mais jail sshd absente"
      fi
    else
      add_info "fail2ban non actif (run: make host-hardening)"
    fi
  else
    add_info "sudo -n indisponible: checks OS hardening limites"
  fi

  if [[ -x scripts/security/env_audit.sh ]]; then
    local env_out
    local env_files=()
    local runtime_infra_env="personal-cloud-infra/.env"
    if [[ -f "personal-cloud-infra/.env.local" ]]; then
      runtime_infra_env="personal-cloud-infra/.env.local"
    fi
    if [[ -f "${runtime_infra_env}" ]]; then
      env_files+=("${runtime_infra_env}")
    fi
    if [[ -f "personal-cloud-api/.env" ]]; then
      env_files+=("personal-cloud-api/.env")
    fi

    if [[ ${#env_files[@]} -eq 0 ]]; then
      add_info "env-audit ignore: aucun .env runtime detecte"
    elif env_out="$(bash scripts/security/env_audit.sh "${env_files[@]}" 2>&1)"; then
      if echo "$env_out" | grep -qi "warnings"; then
        add_info ".env audit signale des warnings (run: make env-audit)"
      else
        say "env-audit: OK"
      fi
    else
      add_problem ".env audit runtime en echec (run: make env-audit)"
    fi
  else
    add_info "env audit indisponible (run: make env-audit)"
  fi

  local infra_env_file="personal-cloud-infra/.env"
  if [[ -f "personal-cloud-infra/.env.local" ]]; then
    infra_env_file="personal-cloud-infra/.env.local"
  fi
  local redundancy_enabled
  redundancy_enabled="$(grep -E '^STORAGE_REDUNDANCY_ENABLED=' "${infra_env_file}" 2>/dev/null | tail -n1 | cut -d'=' -f2- | tr '[:upper:]' '[:lower:]' | xargs || true)"
  local redundancy_active=""
  local redundancy_reason=""
  local redundancy_volume_count=""
  local redundancy_host_disk_count=""
  if [[ -x "scripts/security/storage_disks_detect.sh" ]]; then
    local detect_out
    detect_out="$(bash scripts/security/storage_disks_detect.sh 2>/dev/null || true)"
    redundancy_active="$(echo "${detect_out}" | awk -F= '/^redundancy_active=/{print $2}' | tail -n1 | xargs || true)"
    redundancy_reason="$(echo "${detect_out}" | awk -F= '/^redundancy_reason=/{print $2}' | tail -n1 | xargs || true)"
    redundancy_volume_count="$(echo "${detect_out}" | awk -F= '/^detected_volume_count=/{print $2}' | tail -n1 | xargs || true)"
    redundancy_host_disk_count="$(echo "${detect_out}" | awk -F= '/^host_disk_count=/{print $2}' | tail -n1 | xargs || true)"
    if [[ -n "${redundancy_volume_count}" ]]; then
      say "storage disks detected: ${redundancy_volume_count}"
    fi
    if [[ -n "${redundancy_host_disk_count}" ]]; then
      say "host physical disks detected: ${redundancy_host_disk_count}"
    fi
  fi
  if [[ "${redundancy_enabled}" == "1" || "${redundancy_enabled}" == "true" || "${redundancy_enabled}" == "yes" || "${redundancy_enabled}" == "on" ]]; then
    if [[ "${redundancy_active}" == "false" ]]; then
      add_info "storage redundancy configured but inactive (${redundancy_reason})"
    else
      local redundancy_state="docs/security/storage-redundancy/last-sync.env"
      if [[ -f "${redundancy_state}" ]]; then
        say "storage redundancy sync: OK"
      else
        add_info "storage redundancy active mais jamais synchronisee (run: make storage-redundancy-sync)"
      fi
      if [[ -n "${redundancy_host_disk_count}" && "${redundancy_host_disk_count}" -lt 2 ]]; then
        add_info "seulement ${redundancy_host_disk_count} disque physique detecte: redondance active en mode test (volumes docker)"
      fi
    fi
  fi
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
    add_info "Aucun .env detecte ("$compose_dir" ou racine)"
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
  local strict_ports="${DOCTOR_STRICT_PORTS:-0}"
  local ports=()
  local -A labels=()
  local front_port api_port mongo_port redis_port dozzle_port photo_ai_port vaultwarden_port

  front_port="${FRONT_PORT:-$(read_runtime_env_value FRONT_PORT)}"
  api_port="${API_HOST_PORT:-$(read_runtime_env_value API_HOST_PORT)}"
  mongo_port="${MONGO_HOST_PORT:-$(read_runtime_env_value MONGO_HOST_PORT)}"
  redis_port="${REDIS_HOST_PORT:-$(read_runtime_env_value REDIS_HOST_PORT)}"
  dozzle_port="${DOZZLE_PORT:-$(read_runtime_env_value DOZZLE_PORT)}"
  photo_ai_port="${PHOTO_AI_HOST_PORT:-$(read_runtime_env_value PHOTO_AI_HOST_PORT)}"
  vaultwarden_port="${VAULTWARDEN_HOST_PORT:-$(read_runtime_env_value VAULTWARDEN_HOST_PORT)}"

  front_port="${front_port:-4200}"
  api_port="${api_port:-6000}"
  mongo_port="${mongo_port:-27021}"
  redis_port="${redis_port:-6383}"
  dozzle_port="${dozzle_port:-8080}"
  photo_ai_port="${photo_ai_port:-8100}"
  vaultwarden_port="${vaultwarden_port:-8222}"

  ports+=("$front_port" "$api_port" "$mongo_port" "$redis_port" "$dozzle_port" "$photo_ai_port" "$vaultwarden_port")
  labels["$front_port"]="front"
  labels["$api_port"]="api"
  labels["$mongo_port"]="mongo"
  labels["$redis_port"]="redis"
  labels["$dozzle_port"]="dozzle"
  labels["$photo_ai_port"]="photo-ai"
  labels["$vaultwarden_port"]="vaultwarden"

  local conflicts=0
  for port in "${ports[@]}"; do
    local line
    [[ -z "$port" ]] && continue
    line=$(ss -ltnp 2>/dev/null | awk -v p=":$port" '$4 ~ p {print}') || true
    if [[ -n "$line" ]]; then
      conflicts=1
      say "${YELLOW}${labels[$port]}:$port occupe${NC}"
      echo "$line"
    else
      say "${GREEN}${labels[$port]}:$port libre${NC}"
    fi
  done
  if [[ "$conflicts" -ne 0 ]]; then
    if [[ "$strict_ports" == "1" || "$strict_ports" == "true" ]]; then
      add_warning "Conflits detectes sur les ports projet"
    else
      say "Ports projet occupes detectes"
    fi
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
  local running_count=0
  local svc_probe
  for svc_probe in $services; do
    if $COMPOSE_CMD -f "$COMPOSE_FILE_PATH" ps -q "$svc_probe" 2>/dev/null | grep -q .; then
      running_count=$((running_count + 1))
    fi
  done
  for svc in $services; do
    local cid
    cid=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" ps -q "$svc" 2>/dev/null || true)
    if [[ -z "$cid" ]]; then
      # Handle one-shot init service that is expected to exit successfully.
      local cid_any
      cid_any=$($COMPOSE_CMD -f "$COMPOSE_FILE_PATH" ps -a -q "$svc" 2>/dev/null || true)
      if [[ "$svc" == "storage-perms" && -n "$cid_any" ]]; then
        local state_any exit_any
        state_any=$(docker inspect -f '{{.State.Status}}' "$cid_any" 2>/dev/null || true)
        exit_any=$(docker inspect -f '{{.State.ExitCode}}' "$cid_any" 2>/dev/null || true)
        if [[ "$state_any" == "exited" && "$exit_any" == "0" ]]; then
          say "- $svc: completed (exit=0)"
          continue
        fi
      fi
      say "- $svc: not running"
      if [[ "$running_count" -eq 0 ]]; then
        add_info "Service $svc absent (stack arretee)"
      else
        add_warning "Service $svc absent"
      fi
      continue
    fi
    local inspect
    inspect=$(docker inspect -f '{{.State.Status}}|{{if .State.Health}}{{.State.Health.Status}}{{end}}|{{.State.ExitCode}}' "$cid" 2>/dev/null || true)
    local status health exitcode
    local ports
    status=$(echo "$inspect" | cut -d'|' -f1)
    health=$(echo "$inspect" | cut -d'|' -f2)
    exitcode=$(echo "$inspect" | cut -d'|' -f3)
    ports=$(docker inspect -f '{{range $containerPort, $bindings := .NetworkSettings.Ports}}{{if $bindings}}{{range $bindings}}{{.HostIp}}:{{.HostPort}}->{{$containerPort}} {{end}}{{end}}{{end}}' "$cid" 2>/dev/null || true)
    ports="${ports%% }"
    if [[ -z "$ports" ]]; then
      ports="none"
    fi
    say "- $svc: status=$status health=${health:-none} exit=$exitcode ports=$ports"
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

check_git_state() {
  say "\n== Git =="
  local strict_git="${DOCTOR_STRICT_GIT:-0}"
  if ! command -v git >/dev/null 2>&1; then
    add_warning "git non installe"
    return
  fi

  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    add_warning "dossier courant hors depot git"
    return
  fi

  local root_dirty
  root_dirty="$(git status --porcelain 2>/dev/null || true)"
  if [[ -n "$root_dirty" ]]; then
    if [[ "$strict_git" == "1" || "$strict_git" == "true" ]]; then
      say "root repo: DIRTY"
      add_warning "root repo contient des changements non commit"
    else
      say "root repo: DIRTY (normal en developpement)"
    fi
  else
    say "root repo: clean"
  fi

  local submodules=(personal-cloud-api personal-cloud-front personal-cloud-infra personal-cloud-shared)
  local dirty_count=0
  local sm
  for sm in "${submodules[@]}"; do
    if [[ ! -d "$sm/.git" && ! -f "$sm/.git" ]]; then
      continue
    fi
    local sm_dirty
    sm_dirty="$(git -C "$sm" status --porcelain 2>/dev/null || true)"
    if [[ -n "$sm_dirty" ]]; then
      if [[ "$strict_git" == "1" || "$strict_git" == "true" ]]; then
        say "- $sm: DIRTY"
        dirty_count=$((dirty_count + 1))
      else
        say "- $sm: DIRTY (normal en developpement)"
      fi
    else
      say "- $sm: clean"
    fi
  done
  if [[ "$dirty_count" -gt 0 && ("$strict_git" == "1" || "$strict_git" == "true") ]]; then
    add_warning "${dirty_count} submodule(s) avec changements non commit"
  fi
}

summary() {
  say "\n== Resume =="
  if [[ ${#PROBLEMS[@]} -gt 0 && "$STRICT_DOCTOR" -eq 1 ]]; then
    say "${RED}FAIL${NC}"
  elif [[ ${#PROBLEMS[@]} -gt 0 || ${#WARNINGS[@]} -gt 0 ]]; then
    say "${YELLOW}WARN${NC}"
  else
    say "${GREEN}OK${NC}"
  fi

  if [[ ${#PROBLEMS[@]} -gt 0 ]]; then
    if [[ "$STRICT_DOCTOR" -eq 1 ]]; then
      say "\nProblemes:"; printf -- "- %s\n" "${PROBLEMS[@]}"
    else
      say "\nProblemes detectes (non bloquants en mode local):"; printf -- "- %s\n" "${PROBLEMS[@]}"
    fi
  fi
  if [[ ${#WARNINGS[@]} -gt 0 ]]; then
    say "\nWarnings:"; printf -- "- %s\n" "${WARNINGS[@]}"
  fi
  if [[ ${#INFOS[@]} -gt 0 ]]; then
    say "\nInfos:"; printf -- "- %s\n" "${INFOS[@]}"
  fi

  say "\nActions recommandees:"
  if [[ ${#PROBLEMS[@]} -gt 0 ]]; then 
    echo "- Corriger d'abord l'infra: make recover"
    echo "- Revalider: make doctor"
    echo "- Avant push: make security-audit"
    echo "- Verifier la config .env: make env-audit"
    echo "- Verifier l'etat git: make git-dirty && make git-status"
  else
    echo "- Stack: make up (ou make restart si besoin)"
    echo "- Hygiene securite: make security-audit"
    echo "- Hygiene .env: make env-audit"
    echo "- Hygiene git: make git-dirty && make git-status"
    echo "- Sync propre si necessaire: make git-sync-all"
  fi
}

main() {
  if is_true "${DOCTOR_STRICT:-}" || is_true "${CI:-}"; then
    STRICT_DOCTOR=1
  fi

  check_prereqs
  collect_info
  check_project
  check_resources
  check_ports
  check_networks
  inspect_services
  check_logs
  check_security_baseline
  check_git_state
  summary

  if [[ ${#PROBLEMS[@]} -gt 0 && "$STRICT_DOCTOR" -eq 1 ]]; then
    exit 2
  fi
  exit 0
}

main "$@"
