# GG-Project NAS Web Storage

This repository includes an additive HTTPS-based personal file manager (NAS Web / Nextcloud-lite style) integrated with existing auth and UI.

## Run the stack

1. Copy environment templates:
   - `cp personal-cloud-infra/.env.example personal-cloud-infra/.env`
   - optional local override: `cp personal-cloud-infra/.env.example personal-cloud-infra/.env.local`
   - `cp personal-cloud-api/.env.example personal-cloud-api/.env` (optional for local API-only runs)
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

## Required env vars (examples only)

Use only sample files for configuration:
- `personal-cloud-infra/.env.example`
- `personal-cloud-api/.env.example`

File feature variables:
- `STORAGE_ROOT` (default `/data`)
- `STORAGE_VOLUMES` (JSON mapping of disks mounted in the API container)
- `FILES_MAX_UPLOAD_BYTES` (default `104857600`, i.e. 100 MB)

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
- production: `personal-cloud-infra/.env.prod` (from `personal-cloud-infra/.env.prod.example`)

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
1. `cp personal-cloud-infra/.env.prod.example personal-cloud-infra/.env.prod`
2. Fill production values and strong secrets.
3. `make up-prod`

Production routing policy:
- frontend: `https://${DOMAIN_BASE}` via `Host(\`${DOMAIN_BASE}\`)`
- API: `https://api.${DOMAIN_BASE}` via `Host(\`api.${DOMAIN_BASE}\`)`
- compatibility alias kept: `https://${DOMAIN_BASE}/api/*`

Production HTTPS:
- enabled only in prod stack (`make up-prod`)
- HTTP automatically redirects to HTTPS
- Let's Encrypt certificates are auto-issued and renewed
- ACME state is persisted at `personal-cloud-infra/traefik/acme/acme.json`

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
