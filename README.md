# GG-Project NAS Web Storage

This repository includes an additive HTTPS-based personal file manager (NAS Web / Nextcloud-lite style) integrated with existing auth and UI.

## Run the stack

1. Ensure environment files exist:
   - `personal-cloud-infra/.env` (required)
   - optional local override: `personal-cloud-infra/.env.local`
   - `personal-cloud-api/.env` (optional for local API-only runs)
2. Start infrastructure:
   - `cd personal-cloud-infra`
   - `docker compose --env-file .env -f docker-compose.yml up -d --build`
3. Open app and API:
   - Front: `http://app.localhost`
   - API: `http://api.localhost`

Local orchestration (`make up`) uses:
- `personal-cloud-infra/.env.local` when present
- otherwise `personal-cloud-infra/.env`

You can print effective values used by the API with:
- `make print-api-env`

## Tests

Frontend:
- `cd personal-cloud-front`
- `npm run test -- --watch=false --browsers=ChromeHeadlessNoSandbox`
- `npm run test:cov -- --watch=false --browsers=ChromeHeadlessNoSandbox`

Notes:
- le front détecte automatiquement `chromium` ou `google-chrome` pour `CHROME_BIN`
- le front utilise un launcher Karma `ChromeHeadlessNoSandbox` pour rester exécutable dans les environnements sandboxés
- les rapports de couverture restent locaux et ne doivent pas être commités

API:
- `cd personal-cloud-api`
- `npm test`
- `npm run test:cov`

Shared:
- `cd personal-cloud-shared`
- `npm test`

Notes:
- `personal-cloud-shared` a maintenant une base de tests runtime légère, centrée sur le code exécutable réel du package
- une grande partie du package reste purement typée, donc la couverture utile y est mécaniquement plus limitée au runtime exporté
- lancer les tests depuis le sous-repo concerné pour éviter de mélanger les dépendances et les rapports

## Share env files between machines (encrypted)

Use Make targets to package/deploy runtime `.env` files securely with GPG.

On the source machine:
- `make env-share-pack`
  - prompts for a GPG passphrase
  - creates `/tmp/gg-envs-<UTC_TIMESTAMP>.tar.gz.gpg`
  - creates checksum `/tmp/gg-envs-<UTC_TIMESTAMP>.tar.gz.gpg.sha256`
- optional (include prod env): `ENV_SHARE_INCLUDE_PROD=1 make env-share-pack`

Transfer archive + checksum to the target machine (example):
- `scp /tmp/gg-envs-<UTC_TIMESTAMP>.tar.gz.gpg /tmp/gg-envs-<UTC_TIMESTAMP>.tar.gz.gpg.sha256 user@host:/tmp/`

On the target machine:
- `ENV_SHARE_ARCHIVE=/tmp/gg-envs-<UTC_TIMESTAMP>.tar.gz.gpg make env-share-unpack`
  - prompts for the same GPG passphrase
  - restores only allowed env file paths
  - stores backups of replaced files under `/tmp/gg-env-backup-<UTC_TIMESTAMP>/`
- `make env-share-verify`
  - runs env audit on runtime env files
  - prints effective env source used by API

## Required env vars

Runtime configuration files:
- `personal-cloud-infra/.env`
- `personal-cloud-infra/.env.local` (optional override)
- `personal-cloud-infra/.env.prod` (production)
- `personal-cloud-api/.env` (optional API-only local runs)

File feature variables:
- `STORAGE_ROOT` (default `/data`)
- `STORAGE_VOLUMES` (JSON mapping of disks mounted in the API container)
- `FILES_MAX_UPLOAD_BYTES` (default `104857600`, i.e. 100 MB)
- `STORAGE_REDUNDANCY_ENABLED` (`true` to enable active disk mirroring)
- `STORAGE_REDUNDANCY_PRIMARY_VOLUME` (default source disk id, e.g. `disk1`)
- `STORAGE_REDUNDANCY_MIRROR_VOLUMES` (comma-separated mirror disk ids, e.g. `disk2,local`)
- `STORAGE_REDUNDANCY_MIN_DISKS` (minimum detected storage volumes required to activate mirroring, default `2`)
- `STORAGE_REDUNDANCY_DEEP_VERIFY` (`true` for SHA256 deep verify, slower)
- `STORAGE_REDUNDANCY_SYNC_CRON` / `STORAGE_REDUNDANCY_VERIFY_CRON` (cron expressions)

Photo AI variables (optional):
- `PHOTO_AI_SERVICE_URL` (example: `http://photo-ai:8100` or `http://localhost:8100`)
- `PHOTO_AI_TIMEOUT_MS` (default `5000`)
- `PHOTO_AI_AUTO_ANALYZE_ON_SEARCH` (default `false`)
- `PHOTO_AI_SEARCH_ANALYZE_LIMIT` (default `8`)

Google OAuth variables:
- `GOOGLE_CLIENT_ID`
- `GOOGLE_CLIENT_SECRET`
- `GOOGLE_REDIRECT_URI` (recommended local callback: `http://localhost:6000/auth/google/callback`)
- `GOOGLE_SCOPES` (preferred space-separated; comma-separated is also supported)
- `FRONTEND_BASE_URL` (recommended local value: `http://localhost:4200`)

Security hardening variables:
- `JWT_ISSUER`, `JWT_AUDIENCE`, `JWT_REFRESH_ISSUER`, `JWT_REFRESH_AUDIENCE`
- `CORS_ALLOWED_ORIGINS` (strict allow-list, no wildcard in production)
- `ENABLE_SECURITY_HEADERS`, `FORCE_HTTPS`
- `ENABLE_CSRF_PROTECTION`, `CSRF_COOKIE_NAME`, `CSRF_HEADER_NAME`
- `RATE_LIMIT_*` settings (global/auth/oauth/contact buckets)
- `FILES_ALLOWED_MIME_TYPES` (optional MIME allow-list for uploads)

## On-disk storage layout

- API container mounts persistent Docker volumes:
  - `storage_data` on `/data`
  - `storage_disk1` on `/data/disk1`
  - `storage_disk2` on `/data/disk2`
- Storage API uses disk IDs (`disk1`, `disk2`, `local`) and only exposes relative paths.
- Files module stores per-user data under `/data/<userId>/...`.
- Path traversal and absolute paths are rejected.
- The backend never resolves a raw client path directly on disk:
  - `files` resolves inside a dedicated user root
  - `storage` / `drive` / `photos` / `shares` resolve from `(volumeId, storageKey)`
  - final paths must stay under the configured mount path or user root
  - symlinks are ignored or rejected on sensitive operations
- Detailed rule: [docs/security/STORAGE_PATH_RESOLUTION.md](docs/security/STORAGE_PATH_RESOLUTION.md)

## File API summary (authenticated only)

- `POST /files/upload` multipart upload (`file`, optional `path`)
- `GET /files` list files/folders (`?path=...`)
- `GET /files/download` download file (`?path=...`)
- `POST /folders` create folder (`{ path }`)
- `DELETE /files` delete file/folder recursively (`?path=...`)
- `PUT /files/move` move/rename (`{ from, to }`)

## NAS Web Storage API summary (authenticated only)

- `GET /storage/disks`
- `GET /storage/tree?diskId=...&path=...`
- `POST /storage/folders` (`{ diskId, parentPath, name }` or `{ diskId, path }`)
- `POST /storage/upload` multipart (`diskId`, optional `path`, `files[]`)
- `GET /storage/download?diskId=...&path=...`
- `DELETE /storage/item` (`{ diskId, path }`)
- `PUT /storage/move` (`{ diskId, from, to }`)
- `PATCH /storage/rename` (`{ diskId, from, to }`)

## Google APIs setup (local/dev/prod)

Local Docker:
- `API_HOST_PORT=6000`
- `GOOGLE_REDIRECT_URI=http://localhost:6000/auth/google/callback`
- `FRONTEND_BASE_URL=http://localhost:4200`

Security behavior:
- local/dev defaults keep HTTPS enforcement disabled (`FORCE_HTTPS=false`) to remain usable on `http://localhost`
- production should set `FORCE_HTTPS=true` and strong secrets (`JWT_SECRET`, `REFRESH_SECRET`, `SESSION_SECRET` >= 32 chars)
- production fails fast on weak/missing critical security configuration

Behind Traefik (`/api`):
- frontend calls Google auth through relative `/api/auth/google/start`
- backend callback still points to the public API callback URL
- after OAuth callback processing, backend always redirects browser to:
  - `${FRONTEND_BASE_URL}/compte?google=connected`
  - or `${FRONTEND_BASE_URL}/compte?google=error`

## Deploy gg-project.fr on a home server (preparation)

This repository is prepared for future self-hosting without changing application code later.

Environment separation:
- local dev: `personal-cloud-infra/.env.local` (optional, falls back to `.env`)
- production: `personal-cloud-infra/.env.prod`

Required production variables:
- `DOMAIN_BASE` (example: `gg-project.fr`)
- `FRONTEND_BASE_URL` (example: `https://gg-project.fr`)
- `API_BASE_URL` (example: `https://api.gg-project.fr`)
- `ACME_EMAIL` (Let's Encrypt account email)

DNS records to create in OVH zone:
- `A` / `AAAA` `gg-project.<tld>` -> home server public IP
- `A` / `AAAA` `api.gg-project.<tld>` -> same public IP
- optional `A` / `AAAA` `traefik.gg-project.<tld>` -> same IP
- optional `A` / `AAAA` `logs.gg-project.<tld>` -> same IP

Network setup on home router:
- forward TCP `80` to Traefik host (`TRAEFIK_HTTP_PORT`)
- forward TCP `443` to Traefik host (`TRAEFIK_HTTPS_PORT`)

IP strategy:
- static IP works directly with OVH `A`/`AAAA` records
- dynamic IP is supported via dynamic DNS updates (DuckDNS or OVH DynHost)
- no cloud-provider assumption is required

Production start:
1. Create `personal-cloud-infra/.env.prod` with production values.
2. Fill production values and strong secrets.
3. `make up-prod`
4. Enable optional prod modules only when needed:
   - Vaultwarden: `make password-manager-up-prod` or `COMPOSE_PROFILES=vault make up-prod`

Production routing policy:
- frontend: `https://${DOMAIN_BASE}` via `Host(\`${DOMAIN_BASE}\`)`
- API: `https://api.${DOMAIN_BASE}` via `Host(\`api.${DOMAIN_BASE}\`)`
- compatibility alias kept: `https://${DOMAIN_BASE}/api/*`

Production HTTPS:
- enabled only in prod stack (`make up-prod`)
- HTTP automatically redirects to HTTPS
- Let's Encrypt certificates are auto-issued and renewed
- ACME state is persisted at `personal-cloud-infra/traefik/acme/acme.json`
- Vaultwarden is no longer started by default in prod; it is behind the Compose profile `vault`

Local behavior remains unchanged:
- `make up` keeps local HTTP workflow for `localhost` development

## Self-hosting with Freebox

This project is ready for a future home deployment on a Free (FR) connection without cloud dependency.

Freebox checklist (when server is available):
- Forward TCP `80` and `443` from Freebox to your Docker host.
- Keep local development unchanged (`make up`, HTTP localhost).
- Use production stack only for domain deployment (`make up-prod`).

DNS at OVH:
- `A`/`AAAA` for `gg-project.fr` -> your home public IP
- `A`/`AAAA` for `api.gg-project.fr` -> same public IP

IP and CG-NAT note:
- This setup assumes inbound IPv4/IPv6 is reachable from the internet.
- If your line is behind CG-NAT, request a public IPv4/full-stack profile from Free before deployment.
- If your IP changes, use dynamic DNS updates (DuckDNS or OVH DynHost).

## Google OAuth + APIs summary (authenticated only)

- `GET /auth/google/start` starts OAuth consent (JSON for API clients, 302 for browser navigation)
- `GET /auth/google/callback` handles callback and always returns `302` to `FRONTEND_BASE_URL/compte?google=connected|error`
- `GET /auth/google/status`
- `POST /auth/google/disconnect`
- `GET /google/drive/files?folderId=root`
- `GET /google/calendar/upcoming?max=10`
- `GET /google/people/contacts?max=50`
- `GET /google/gmail/messages?max=20&q=...`
- `GET /google/gmail/message/:id`
- `POST /google/gmail/send` (`{ to, subject, text?, html? }`)
- `GET /google/calendar/list`
- `GET /google/calendar/events?calendarId=...&timeMin=...&timeMax=...`
- `POST /google/calendar/events` (`{ calendarId?, summary, start, end, description?, location? }`)

No public file access is enabled.

## Makefile detailed reference

This section complements the existing docs and details what each `make` target does.

### Core variables used by Makefile
- `COMPOSE`: defaults to `docker compose`.
- `COMPOSE_FILE`: first existing file among `personal-cloud-infra/docker-compose.local.yml`, `personal-cloud-infra/docker-compose.yml`, `docker-compose.yml`.
- `INFRA_ENV_FILE`: `personal-cloud-infra/.env.local` if present, otherwise `personal-cloud-infra/.env`.
- `INFRA_ENV_FILE_PROD`: `personal-cloud-infra/.env.prod`.
- `COMPOSE_FILE_PROD`: `personal-cloud-infra/docker-compose.prod.yml`.

### Make command logging and UI
- Every `make <target>` recipe is wrapped by `scripts/make/run_logged_target.sh`.
- Logs are stored as JSONL in `.make-logs/history.jsonl` (ignored by git).
- Logs are also mirrored to `scripts/make/logs/history.jsonl` so the API admin endpoint can read them.
- Each entry contains: target, requested goals, status, exit code, duration, user/host, cwd, full command.
- `make make-logs [n=50|all]`: show recent log entries.
- `make make-logs-clear`: truncate the log file.
- `make make-logs-ui`: start a local web UI (default `http://127.0.0.1:8787`) to filter/search logs.
- Admin API endpoint (admin role): `GET /admin/make-logs?limit=200&status=success|failure&target=<target>&q=<text>`

### Android APK (Capacitor)
- `make apk-init`
  - installs Capacitor packages in `personal-cloud-front`
  - creates `capacitor.config.ts` if missing
  - adds Android platform (`personal-cloud-front/android`) if missing
- `make apk-sync`
  - runs Angular production build then `npx cap sync android`
  - fixes the common error: missing `dist/personal-cloud-front/browser/index.html`
- `make apk-build`
  - runs `apk-sync`, then `./gradlew assembleDebug`
  - uses local Gradle cache in `.gradle/apk-gradle-home`
  - output: `personal-cloud-front/android/app/build/outputs/apk/debug/app-debug.apk`
- `make apk-release`
  - runs `apk-sync`, then `./gradlew assembleRelease`
  - output: unsigned release APK in `.../release/app-release-unsigned.apk`
- `make apk-install`
  - installs existing debug APK with `adb install -r`
- `make apk-install-build`
  - runs `apk-build`, then installs debug APK
- `make apk-open`
  - opens Android project in Android Studio (`npx cap open android`)

### Local and production lifecycle
- `make up`: runs `scripts/docker/local_up.sh`.
  - picks local env file (`.env.local` > `.env`)
  - runs `make env-audit` equivalent on the selected env file before startup
  - auto-creates project network/volumes if missing
  - auto-selects free ports for Traefik/Dozzle/API when needed
  - runs `docker compose up -d --build`
  - auto-detects Mongo auth failure and triggers `make mongo-fix-auth` if required
- `make up-front`: same as `up` with `COMPOSE_PROFILES=front`.
- `make front-up`: alias to `up-front`.
- `make down`: stops local stack with current compose/env.
- `make restart`: `down` then `up`.
- `make restart-front`: `down` then `up-front`.
- `make logs s=<service>`: follow local logs (`--tail=200`) for all services or one service via `s=...`.
- `make doctor`: runs infra diagnostics (`scripts/docker/doctor.sh`).
- `make clean`: safe cleanup (`scripts/docker/clean.sh --project-only`).
- `make recover`: guided recovery (`scripts/docker/recover.sh`).
- `make reset`: force recovery reset (`scripts/docker/recover.sh --reset-all --yes`).

- `make up-prod`: runs `scripts/docker/prod_up.sh` with `.env.prod`.
  - requires `ENV=production`
  - runs `make env-audit` equivalent on `.env.prod` before startup
  - ensures external prod networks/volumes exist
  - ensures `personal-cloud-infra/traefik/acme/acme.json` exists with secure permissions
  - starts prod compose files in detached mode with build
- `make down-prod`: stops prod stack.
- `make restart-prod`: `down-prod` then `up-prod`.
- `make logs-prod s=<service>`: follow prod logs.
- `make print-api-env-prod`: print effective prod env values.

### Environment inspection
- `make print-api-env`: runs `scripts/docker/print_effective_env.sh`.
  - prints resolved env source and key OAuth/frontend values
  - if API container is running, prints effective env from inside container

### Security and hardening targets
- `make security-audit`: runs `scripts/docker/security_audit.sh`.
  - checks project containers for:
    - forbidden direct `/var/run/docker.sock` mounts (except proxy/dozzle)
    - root user on internet-facing services (`_api`, `_worker`, `_photo_ai`, `_front`)
    - missing CPU/RAM limits on key services
  - exits non-zero on failure
- `make security-audit-cron`: installs user cron every 30 minutes:
  - `make security-audit >> docs/security/security-audit.log`
- `make docker-autoupdate-cron`: installs user cron at `03:30` daily:
  - `docker compose ... pull` then `docker compose ... up -d` on prod files
  - logs to `docs/security/docker-autoupdate.log`
- `make os-auto-updates`: runs `scripts/security/ensure_os_auto_updates.sh`.
  - installs/enables `unattended-upgrades`
  - configures `/etc/apt/apt.conf.d/20auto-upgrades`
- `make host-hardening`: runs `scripts/security/setup_host_hardening.sh`.
  - installs `ufw` + `fail2ban`
  - sets firewall defaults (`deny incoming`, `allow outgoing`)
  - opens SSH (default port 22), HTTP 80, HTTPS 443
  - writes fail2ban sshd jail override and enables service
- `make env-audit`: runs `scripts/security/env_audit.sh`.
  - audits runtime `.env` files without printing secret values
  - fails on weak/placeholder secrets and risky flags (debug reset, wildcard CORS, weak dashboard password)
  - enforces stricter checks automatically on production env files (`*.prod*`)
- `make domain-dns-check`: runs `scripts/security/domain_dns_check.sh`.
  - checks DNS resolution for root, `www`, and `api` hostnames
  - flags OVH parking IP drift and missing API DNS
  - reports DNSSEC DS presence when `dig` is available
- `make domain-dns-check-cron`: installs periodic DNS checks in user cron:
  - `make domain-dns-check >> docs/security/domain-dns-check.log`
- `make network-exposure-check`: runs `scripts/security/network_exposure_check.sh`.
  - inspects non-loopback TCP listeners on the host
  - fails if sensitive ports are exposed outside loopback
  - warns for unexpected public bindings outside the allowed list
- `make admin-console-up`: starts only the low-interaction local admin console profile.
  - binds by default on `http://127.0.0.1:8999`
  - uses dedicated Docker network `${COMPOSE_PROJECT_NAME}_admin_console`
  - writes JSONL events to dedicated volume `${COMPOSE_PROJECT_NAME}_admin_console_logs`
- `make admin-console-down`: stops the local admin console without touching core services.
- `make admin-console-logs`: tails local admin console container logs.
- `make admin-console-up-prod`: starts the production admin console route on `https://admin-console.${DOMAIN_BASE}`.
  - keeps the admin console isolated from `internal`, `vault` and `mail`
  - only `traefik` and `admin-console` share the dedicated network
- `make admin-console-down-prod`: stops the production admin console only.
- `make admin-console-logs-prod`: tails production admin console container logs.
- `make admin-console-review`: reads admin console JSONL events and writes a dated report under `docs/security/`.
- `make admin-console-review-cron`: installs a periodic review cron (default every 15 minutes).
- `make security-max`: runs full hardening gate sequence:
  - `env-audit`
  - `security-audit`
  - `doctor`
  - `domain-dns-check`
  - `network-exposure-check`
  - `pentest-final`
- `make runtime-secrets-rotate`: runs `scripts/security/rotate_runtime_secrets.sh`.
  - rotates local runtime secrets in infra/API `.env` files
  - backs up previous `.env` files into `docs/security/runtime-secrets/`
  - regenerates Traefik basic-auth file
  - syncs Mongo root password on the persisted volume by default
  - supports `DRY_RUN=1` for planning only
- `make backup-create`: runs `scripts/security/backup_create.sh`.
  - creates timestamped snapshot under `docs/backups/<UTC_TIMESTAMP>/`
  - dumps Mongo DB (`mongodump --archive --gzip`)
  - archives storage Docker volumes (`storage_data`, `storage_disk1`, `storage_disk2`) and `vaultwarden_data`
  - writes `manifest.txt`, `SHA256SUMS`, and updates `docs/backups/latest` symlink
- `make backup-restore-test`: runs `scripts/security/backup_restore_test.sh`.
  - validates snapshot checksums
  - validates storage archives integrity (`tar -tzf`)
  - restores Mongo dump into temporary DB and checks `db.stats()`
  - drops temporary DB after validation
  - does not overwrite active storage volumes
  - detailed scope: [docs/security/BACKUP_RESTORE_SCOPE.md](docs/security/BACKUP_RESTORE_SCOPE.md)
- `make backup-restore-volume-test`: runs `scripts/security/backup_restore_volume_test.sh`.
  - restores each archived volume into a separate temporary directory under `/tmp`
  - compares archived paths with restored paths for each volume archive
  - never mounts or overwrites active Docker volumes
  - supports `KEEP_RESTORE_DIR=1` to inspect restored files manually
- `make storage-redundancy-sync`: runs `scripts/security/storage_redundancy_sync.sh`.
  - mirrors primary storage volume to all configured mirrors
  - verifies file count/size parity (and optional deep hash check)
  - writes status in `docs/security/storage-redundancy/last-sync.env`
- `make storage-redundancy-verify`: runs `scripts/security/storage_redundancy_verify.sh`.
  - verifies parity between primary and mirror volumes without modifying data
  - writes status in `docs/security/storage-redundancy/last-verify.env`
- `make storage-redundancy-repair target=<volume> [source=<volume>]`:
  - rebuilds a failed/replaced target volume from a healthy source volume
  - default source is configured primary redundancy volume
- `make storage-redundancy-cron`: installs periodic mirroring + nightly verify jobs:
  - sync job: `make storage-redundancy-sync`
  - verify job: `make storage-redundancy-verify`
- `make storage-disks-detect`: shows detected storage disks/volumes and whether redundancy is active or waiting for enough disks.
- `make pentest-final`: runs `scripts/security/pentest_final.sh`.
  - executes `npm audit --omit=dev` for API and frontend
  - executes DAST checks (`scripts/security/dast-check.mjs`) with Docker-network fallback
  - generates signed report:
    - `docs/security/pentest-final-report.md`
    - `docs/security/pentest-final-report.sha256`

### Security documentation
- Action plan: [docs/security/CYBERSECURITY_ACTION_PLAN.md](docs/security/CYBERSECURITY_ACTION_PLAN.md)
- Attack surface review: [docs/security/ATTACK_SURFACE_REVIEW.md](docs/security/ATTACK_SURFACE_REVIEW.md)
- Hardening checklist: [docs/security/HARDENING_CHECKLIST.md](docs/security/HARDENING_CHECKLIST.md)
- Detection and monitoring: [docs/security/DETECTION_AND_MONITORING.md](docs/security/DETECTION_AND_MONITORING.md)
- Honeypot strategy: [docs/security/HONEYPOT_STRATEGY.md](docs/security/HONEYPOT_STRATEGY.md)
- Controlled offensive validation: [docs/security/CONTROLLED_OFFENSIVE_VALIDATION.md](docs/security/CONTROLLED_OFFENSIVE_VALIDATION.md)
- Incident response runbook: [docs/security/INCIDENT_RESPONSE_RUNBOOK.md](docs/security/INCIDENT_RESPONSE_RUNBOOK.md)
- Exposed secrets rotation: [docs/security/EXPOSED_SECRETS_ROTATION_CHECKLIST.md](docs/security/EXPOSED_SECRETS_ROTATION_CHECKLIST.md)
- Backup/restore scope: [docs/security/BACKUP_RESTORE_SCOPE.md](docs/security/BACKUP_RESTORE_SCOPE.md)

### Mongo auth recovery
- `make mongo-fix`: runs `scripts/docker/mongo_fix_auth.sh`.
- `make mongo-fix-auth`: alias to `mongo-fix`.
  - stops mongo service
  - starts temporary `mongo:7` with `--noauth` on same volume
  - creates/updates root user password in `admin`
  - stops temporary container
  - data-preserving repair path

### Git helper targets
- `make git-status`: `git status` + `git submodule status`.
- `make git-dirty`: shows dirty state for key submodules.
- `make git-pull`: root `git pull --ff-only`, sync/update submodules, fetch each submodule.
- `make git-sync`: for clean submodules, fetch and switch to `origin/main` or `origin/master`.
- `make git-sync-all`: auto-stash infra/shared then sync.
- `make git-commit-all`: commit changes in each submodule with one message.
- `make git-push-all`: pushes submodules then root repo (fails if dirty).
- `make git-push-gg`: commits/pushes selected root/tooling files and submodule pointers.
- `make git-dirty-infra`: porcelain status only for `personal-cloud-infra`.
- `make git-dirty-shared`: porcelain status only for `personal-cloud-shared`.
- `make git-stash-list`: list stashes for infra/shared.
- `make git-stash-infra`: stash infra work.
- `make git-stash-shared`: stash shared work.
- `make git-stash-apply-infra`: apply `stash@{0}` in infra.
- `make git-stash-apply-shared`: apply `stash@{0}` in shared.
- `make git-unstage-infra`: unstage infra changes.
- `make git-restash-infra`: re-stash infra.
- `make git-push-shared msg="..."`: apply stash, commit and push shared.
- `make git-push-stashes`: apply/commit/push/drop all stashes for infra and shared.
- `make git-commit-push-all msg="..."`: full commit/push flow across all repos + stashes + root.

### Recommended workflows (with git helpers)

- Daily dev start:
  - `make doctor`
  - `make up`
  - `make logs s=api`
- Before commit/push:
  - `make doctor`
  - `make security-audit`
  - `make git-dirty`
  - `make git-status`
- If local infra/shared changes block sync:
  - `make git-sync-all` (auto-stash infra/shared then sync tracked branches)
  - `make git-stash-list` (inspect saved stashes)
- Safe multi-repo push strategy:
  - `make git-commit-all msg=\"<message>\"`
  - `make git-push-all`
- One-shot automation (all repos + stashes):
  - `make git-commit-push-all msg=\"<message>\"`
