#!/usr/bin/env bash
# Compose smoke test: build the demo stack from this checkout, start it with
# synthetic secrets under the dedicated gg-project-demo project, run HTTP
# checks, restart the API and the whole stack to verify persistence, then
# remove the containers and the test volumes. Never touches other projects.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INFRA="$(cd "$HERE/../../../GG-Infra" && pwd)"
WORK="${SMOKE_WORK_DIR:-$(mktemp -d)}"; mkdir -p "$WORK"
ENV_FILE="$WORK/demo.env"; CREDS="$WORK/creds"
python3 -I "$HERE/make-env.py" "$INFRA/.env.demo.example" "$ENV_FILE"
# Test copy of the Traefik dynamic configuration plus a one-day self-signed
# certificate for the test names, so the strict TLS options can be served.
export SMOKE_TRAEFIK_DYNAMIC="$WORK/traefik-dynamic"; mkdir -p "$SMOKE_TRAEFIK_DYNAMIC"
cp "$INFRA"/traefik/dynamic/*.yml "$SMOKE_TRAEFIK_DYNAMIC/"
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj "/CN=demo.gg-project.test" \
  -addext "subjectAltName=DNS:demo.gg-project.test,DNS:www.demo.gg-project.test,DNS:api.demo.gg-project.test" \
  -keyout "$SMOKE_TRAEFIK_DYNAMIC/smoke.key" -out "$SMOKE_TRAEFIK_DYNAMIC/smoke.crt" 2>/dev/null
chmod 644 "$SMOKE_TRAEFIK_DYNAMIC"/*
cat > "$SMOKE_TRAEFIK_DYNAMIC/smoke-certificates.yml" <<'YAML'
tls:
  certificates:
    - certFile: /etc/traefik/smoke/smoke.crt
      keyFile: /etc/traefik/smoke/smoke.key
YAML
export ENV_FILE
COMPOSE=(docker compose --env-file "$ENV_FILE" -f "$INFRA/docker-compose.yml"
  -f "$INFRA/docker-compose.prod.yml" -f "$INFRA/docker-compose.demo.yml" -f "$HERE/override.yml")

project=$("${COMPOSE[@]}" config --format json | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["name"])')
[[ "$project" == gg-project-demo ]] || { echo "refusing to run: project is $project" >&2; exit 1; }
if docker volume ls -q | grep -q '^gg-project-demo_'; then
  echo "refusing to run: gg-project-demo volumes already exist" >&2; exit 1
fi
RESOURCES="$INFRA/scripts/demo-resources.sh"
cleanup() { "${COMPOSE[@]}" logs --no-color --tail 200 > "$WORK/compose.log" 2>&1 || true
  "${COMPOSE[@]}" down -v --remove-orphans > /dev/null 2>&1 || true
  # The stack's networks and data volumes are external: remove them explicitly.
  bash "$RESOURCES" remove-volumes || true
  bash "$RESOURCES" remove-networks || true; }
trap cleanup EXIT

bash "$INFRA/scripts/demo-validate.sh"
bash "$RESOURCES" create
"${COMPOSE[@]}" build
wait_ready() {
  "${COMPOSE[@]}" up -d --wait --wait-timeout 300
  for _ in $(seq 1 60); do
    code=$(curl -sk -m 5 -o /dev/null -w '%{http_code}' \
      --resolve api.demo.gg-project.test:18443:127.0.0.1 https://api.demo.gg-project.test:18443/health || true)
    [[ "$code" == 200 ]] && return 0; sleep 2
  done
  echo "api not reachable through Traefik" >&2; return 1; }

echo "== start"; wait_ready; "${COMPOSE[@]}" ps
bash "$HERE/checks.sh" full "$CREDS"
echo "== restart api"; "${COMPOSE[@]}" restart api; wait_ready
bash "$HERE/checks.sh" login "$CREDS"
echo "== stop and start the whole stack (volumes kept)"; "${COMPOSE[@]}" down; wait_ready
bash "$HERE/checks.sh" login "$CREDS"
echo "compose smoke test passed"
