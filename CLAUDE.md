# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository structure

This is a monorepo of **independent git repositories** wired together as git submodules, not a single-repo workspace:

- `GG-Front/` — Angular 19 frontend (standalone components, no NgModules)
- `GG-API/` — NestJS 11 backend (MongoDB via Mongoose, Redis for rate limiting)
- `GG-Shared/` — TypeScript-only contract package (`gg-shared` on npm registry naming, but consumed locally)
- `GG-Infra/` — docker-compose stacks + Traefik config for local/prod deployment
- `GG-AI/` — Python/FastAPI microservice (PyTorch ResNet50 photo analysis). **Not a submodule** — it's a plain directory tracked directly by the root repo, unlike the other four.

Each submodule is frequently checked out in **detached HEAD**, pinned to a specific commit rather than tracking its own `main`/`master` branch — that branch can be behind or diverged from the submodule's own `origin/main`. Don't assume a submodule's working tree is on a real branch; check with `git status` / `git branch --show-current` before committing inside one. After committing inside a submodule, the root repo's pointer to it must also be committed (`git add <submodule-path> && git commit`) or the bump is lost.

`GG-Shared` is the single source of truth for DTOs/types shared between front and back. Both `GG-Front` and `GG-API` consume it via `"gg-shared": "file:../GG-Shared"` (a local symlink through `node_modules`, resolving to `GG-Shared/dist`, not `src`) — run `npm run build` in `GG-Shared` after editing its `src/` for the compiled types to reach either consumer. There is no CI step enforcing that `GG-Front`/`GG-API` and `GG-Shared` stay in sync; a type added to a DTO interface without a matching field actually being sent over the wire (or vice versa) won't be caught until runtime.

## Commands

Run these from inside the relevant submodule directory (`cd GG-Front`, `cd GG-API`, `cd GG-Shared`), not from the repo root.

### GG-Front (Angular)
- `npm run typecheck` — `tsc --noEmit`, also what `npm run lint` runs
- `npm run build` — production build (`ng build --configuration production` for the real bundle-size numbers)
- `npm test` — Karma/Jasmine unit tests (headless Chrome via a custom launcher that auto-detects `CHROME_BIN`)
- `npm run test:cov` — same, with coverage
- Single spec: `npm test -- --include='**/some.component.spec.ts'` (flags pass through to `ng test`)
- `npm run test:e2e` — Playwright e2e; requires `npx playwright install chromium` once, and a dev server already running at `http://localhost:4200` (`npm start`) — there's no `webServer` auto-start in `playwright.config.ts`
- Single e2e file: `npx playwright test e2e/some.spec.ts`

### GG-API (NestJS)
- `npm run typecheck` — `tsc --noEmit`
- `npm run build` — `nest build`
- `npm test` / `npm run test:cov` — Jest
- Single spec: `npx jest src/some/thing.service.spec.ts`
- `npm run start:dev` — watch mode; `npm run start:local` sets `NODE_ENV=local`
- Running the built app directly (`node -r dotenv/config dist/main.js`) needs `.env` loaded manually — Nest doesn't call `dotenv.config()` itself, and `MONGO_URI`/`REDIS_HOST` in `.env` point at Docker Compose service hostnames (`mongo`, `redis`), which won't resolve outside the compose network. For a bare-metal smoke test, override e.g. `MONGO_URI=mongodb://127.0.0.1:27017/...`.
- In production mode, `src/common/config.validation.ts` refuses to boot without `JWT_SECRET`/`REFRESH_SECRET`/`SESSION_SECRET` each ≥32 chars — this also fires for a local `node dist/main.js` unless `NODE_ENV` is set to something other than `production`.

### GG-Shared
- `npm run build` — must run before a consumer (`GG-Front`/`GG-API`) will see changes, since they import compiled `dist/`
- `npm test` — Node's built-in test runner (`node --test`) against `test/*.test.js`, not Jest

### Whole-stack (from repo root, or via Makefile)
- `make up` — `docker compose` local stack (uses `GG-Infra/.env.local` if present, else `GG-Infra/.env`)
- `make print-api-env` — print effective API env vars as resolved by the compose stack
- See `README.md` for the full env var reference, Traefik/OAuth routing behavior, and the encrypted env-sharing (`make env-share-pack`/`env-share-unpack`) workflow.
- Integration smoke test: `bash scripts/testing/compose-smoke/run.sh` (also the `Compose smoke test` workflow). It runs the prod Compose graph as project `gg-project-demo` with a generated throwaway env, a self-signed cert and ports bound to `127.0.0.1:18080/18443`, then tears down its own volumes. It refuses to start if `gg-project-demo_*` volumes already exist. Never point it, or any test, at the owner's `gg-project_*` volumes or real data. See `docs/INSTALLATION.md`.

### Integration facts (verified in T10, Docker Engine 29)
- `docker-compose.yml` alone does not start: networks and volumes are `external` and routes live in `docker-compose.prod.yml`. Create resources with `GG-Infra/scripts/demo-resources.sh create` (demo) or `scripts/docker/local_up.sh` (local).
- Traefik must stay ≥ v3.8 (v3.0 speaks Docker API 1.24, which Docker 29 rejects). Reference the TLS option as `tls.options=default`, not `default@file`; `sniStrict` is on, so a handshake without a matching cert fails.
- In production mode the API refuses origins containing `localhost`, and `FORCE_HTTPS` answers 308 unless `x-forwarded-proto: https` is set — which is why the API healthcheck sends that header and expects 401 on `/welcome/summary`.
- `POST /auth/register` creates an inactive user and answers 401 "pending admin approval"; login works only after an admin activates the account.
- The Angular production build needs about 3 GB of RAM. Cap Docker builds (for example a `docker-container` buildx builder with `--driver-opt memory=3g`) and non-Docker builds (`systemd-run --user --scope -p MemoryMax=5G`): an uncapped build has already crashed the host. On hosts where IPv6 resolves but does not route, Node 20 builds time out on npm/fonts; `NODE_OPTIONS=--no-network-family-autoselection` works around it locally — do not commit it.

### Repository and CI facts
- All five repositories are public; histories of GG-API, GG-Front and GG-Infra were rewritten to remove secrets. Never reintroduce old history (no plain `git pull` from an old clone, no force push). Submodules are cloned anonymously over HTTPS; there is no `SUBMODULES_PAT`.
- Workflows pin actions by SHA, use `contents: read` and `persist-credentials: false`, and upload artifacts only on failure (3-day retention). Keep those properties when editing a workflow.
- Coverage: GG-Shared 100 %, GG-API ~45 % statements, GG-Front ~99 % over instrumented files only (about half of `src` is not loaded by any spec), GG-AI untested. The historical 95 % target is not met; never lower a threshold or exclude files to reach it.

## Architecture

**Auth model**: `JwtAuthGuard` is registered as the global `APP_GUARD` in `GG-API/src/app.module.ts` — every route requires a valid JWT by default. Public routes opt out explicitly with `@Public()` (`GG-API/src/common/public.decorator.ts`), not the other way around. Access tokens live in memory only on the front (`TokenStorageService`), refresh tokens are httpOnly cookies. See `docs/AUTHORIZATION_MODEL.md` for the owner-scoped data-access model: authenticated routes always filter by the current `userId`; there is no general-purpose per-resource ACL for business data — only admin-managed capabilities and explicit token-based public shares (`shares` module) cross that boundary.

**Two historical ACL implementations coexist**: `GG-API/src/acl/` (`AclService`, mounted at `/acl`) dates from the initial commit and is not used by anything — no injector references `AuthorizationService` (`common/authz.service.ts`) outside its own file, and the front never calls `/acl`. The live admin-facing ACL system is `AclRulesService` (`GG-API/src/admin/acl-rules.service.ts`), consumed by `storage.controller.ts`/`admin.controller.ts` and by the front via `/admin/acl`. Don't build on `src/acl/` without checking whether it's still meant to be revived.

**Service boundaries**: `GG-API` talks to `GG-AI` over plain HTTP (`PhotoAiService.tryRemoteAnalyze`, `GG-API/src/photos/photo-ai.service.ts`) for photo keyword/caption extraction, with a soft-fail fallback (`buildFallback`) that runs local heuristics if the AI service is unreachable or times out. The call is authenticated by an optional shared-secret header (`PHOTO_AI_SERVICE_TOKEN` / `X-Internal-Token`) — unset by default, so the AI service falls back to relying on Docker network isolation alone (it's not exposed in `docker-compose.yml`'s prod stack, only in `docker-compose.local.yml`, bound to `127.0.0.1`).

**Storage abstraction**: file-backed modules (`files`, `storage`, `drive`, `photos`, `shares`) never resolve a raw client-supplied path directly — they resolve through `(volumeId, storageKey)` pairs via `GG-API/src/common/storage-path.ts` / `storage-volumes.ts`, scoped under a configured mount path or per-user root, rejecting symlinks and traversal. See `docs/security/STORAGE_PATH_RESOLUTION.md`.

**Pagination**: the shared `PaginatedResponseDto<T>`/`PaginationQueryDto` (`GG-Shared/src/common/pagination.ts`) is the standard shape (`{items, page, pageSize, total}`) for bounded lists — used by `photos`, `notes`, `drive`, `contacts`. Calendar endpoints deliberately don't use it; they're queried by date range, not by page.

**Frontend routing**: every route in `GG-Front/src/app/app.routes.ts` uses `loadComponent` (lazy-loaded, standalone components) — there is no eager-loaded feature module. Keep new routes lazy; adding a static top-level import for a feature component defeats the initial-bundle-size budget enforced in `angular.json`.
