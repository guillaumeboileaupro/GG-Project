# Security Audit

Date: 2026-07-12
Scope: `GG-Project` root, `personal-cloud-api`, `personal-cloud-infra`, root security scripts

## Scope and method

This audit combined:

- automated checks already present in the repository;
- manual review of high-risk code paths;
- infra review of active and alternate Compose definitions;
- targeted verification of auth, public sharing, logging and storage path handling.

Commands executed during this audit:

- `make env-audit`
- `make security-audit`
- `make network-exposure-check`
- `make domain-dns-check`
- manual source review with `rg`, `sed`, `nl`

## Automated check summary

### `make env-audit`

Result: `PASS`

Notes:

- `personal-cloud-infra/.env`, `.env.local`, `.env.prod` and `personal-cloud-api/.env` passed the repository audit rules.
- only informational findings remained on local HTTP development settings.

### `make security-audit`

Result: `PASS (non-conclusive runtime scope)`

Notes:

- no running containers existed for project `gg-project` during the audit;
- the script did not detect runtime issues, but this also means no live container posture was verified.

### `make network-exposure-check`

Result: `PASS`

Notes:

- no non-loopback listeners were detected from the current host session;
- no Docker service was exposing `0.0.0.0` ports at audit time.

### `make domain-dns-check`

Result: `FAIL (environment-limited / not treated as confirmed product finding)`

Notes:

- the command returned no resolution for `gg-project.fr`, `www.gg-project.fr` and `api.gg-project.fr`;
- because this audit ran in a restricted execution environment, that result is not sufficient alone to conclude a production DNS misconfiguration.

## Findings

### 1. Critical: admin MFA can be bypassed through `POST /auth/register`

Severity: `CRITICAL`

Evidence:

- `personal-cloud-api/src/auth/auth.service.ts:89-100`
- `personal-cloud-api/src/auth/auth.service.ts:145-157`
- `personal-cloud-api/src/auth/auth.controller.ts:25-37`

What happens:

- `AuthService.register()` checks whether the email already exists;
- if the account exists and the password matches, the method directly returns `buildAuthResponse(existingUser, meta)`;
- the MFA enforcement logic for admin users exists only in `login()`, not in `register()`.

Impact:

- an existing admin account with valid password but without MFA can obtain a session through the public registration route;
- this bypasses the explicit `REQUIRE_ADMIN_MFA` policy enforced in the login flow;
- the registration endpoint becomes an alternate authentication path for existing accounts.

Why this matters:

- this is a direct authentication-policy bypass, not a hardening gap;
- it weakens the strongest server-side admin control currently documented in production policy.

Recommended remediation:

- remove the “existing user with matching password returns session” behavior from `register()`;
- force all existing-account authentication through `login()`;
- add a regression test that proves an admin without MFA cannot obtain tokens through `/auth/register`.

### 2. Medium: archived Compose files still contain unsafe host networking and writable Docker socket mounts

Severity: `MEDIUM`

Evidence:

- `personal-cloud-infra/docker-compose-backup/docker-compose.local.yml:76`
- `personal-cloud-infra/docker-compose-backup/docker-compose.local.yml:98`
- `personal-cloud-infra/docker-compose-backup/docker-compose.local.yml:104`
- `personal-cloud-infra/docker-compose-backup/docker-compose.yml:116`
- `personal-cloud-infra/docker-compose-backup/docker-compose.simple.yml:12`
- `personal-cloud-infra/docker-compose-backup/docker-compose.simple.yml:18`
- `personal-cloud-infra/docker-compose-backup/docker-compose.simple.yml:39`

What happens:

- backup Compose variants kept in the repository still use `network_mode: host`;
- backup variants also mount `/var/run/docker.sock:/var/run/docker.sock` without `:ro`.

Impact:

- if a maintainer or script accidentally uses those archived Compose files, services regain broad host network exposure;
- a compromised Dozzle instance in those variants would gain full Docker daemon control through a writable socket mount;
- these files can silently reintroduce risks that the main stack has already reduced.

Why this matters:

- the active stack is more hardened, but the repository still contains easier-to-misuse operational fallbacks;
- in incident conditions, operators often reach for “backup” files quickly.

Recommended remediation:

- remove the backup Compose files from the operational path if they are obsolete;
- otherwise harden them to the same baseline as the primary stack;
- at minimum add a top-level warning that these files are unsafe and must not be used in production.

### 3. Medium: shared-file path resolution lacks a hard boundary check on persisted `storageKey`

Severity: `MEDIUM`

Evidence:

- `personal-cloud-api/src/common/storage-path.ts:8-21`
- `personal-cloud-api/src/shares/public-shares.controller.ts:24-26`
- `personal-cloud-api/src/shares/public-shares.controller.ts:42-44`
- `personal-cloud-api/src/shares/public-shares.controller.ts:55-57`

What happens:

- `resolveStoragePath()` builds paths with `join(resolveStorageMountPath(volumeId), storageKey)`;
- this helper does not verify that the final resolved path stays under the intended storage mount;
- public share endpoints trust `file.storageKey` from persistence and open the resulting path directly.

Impact:

- no direct exploit path was confirmed from current public input handling;
- however, if a malformed or tampered `storageKey` reaches the database, share endpoints can read from an unintended filesystem path relative to the selected mount.

Why this matters:

- the project already applies strong path normalization in higher-level storage services;
- this helper is a weaker secondary control and is used by public read endpoints, so defense in depth is missing exactly where exposure is highest.

Recommended remediation:

- harden `resolveStoragePath()` to resolve the final path and verify mount containment;
- reject any `storageKey` that escapes the mount root;
- add regression tests around traversal-like stored keys for share and thumbnail access.

## Remediation status

Status as of `2026-07-12` after code and infra fixes:

| Finding | Status | Remediation summary |
|---|---|---|
| Admin MFA bypass through `POST /auth/register` | `FIXED` | `AuthService.register()` now rejects any existing account with `ConflictException` instead of issuing a session, and `auth.service.spec.ts` includes a regression test proving an admin without MFA cannot obtain tokens through `register()`. |
| Unsafe archived backup Compose variants | `FIXED` | `docker-compose-backup/*.yml` no longer rely on `network_mode: host`, loopback-only binds were added where exposure remained useful, Redis protected mode was restored, and Dozzle mounts the Docker socket read-only. |
| Shared-file path resolution without mount-boundary enforcement | `FIXED` | `storage-path.ts` now resolves and verifies child paths against the storage root before access, and regression tests cover traversal-like `storageKey` values including public share download/image paths. |

## Positive observations

- environment validation is strong and blocks weak auth secrets in production.
- production config enforces HTTPS, CSRF, strict origin checks and admin MFA flags.
- request IDs, rate limiting and security-event persistence are already integrated.
- public share tokens use strong random bytes and are indexed uniquely.
- the main Compose stack uses better isolation than the archived backup variants.

## Limits of this audit

- no full live stack was running, so container runtime findings are limited.
- DNS checks were executed from a restricted environment and are not treated as a confirmed production failure.
- no external dependency scan such as `npm audit` or a full `make pentest-final` run was completed in this pass.
- this audit did not include authenticated browser testing of the frontend.

## Recommended next steps

1. Fix the admin MFA bypass in `AuthService.register()` first.
2. Remove or harden `docker-compose-backup/*` before they are reused operationally.
3. Add mount-boundary checks to `resolveStoragePath()` and cover them with tests.
4. Re-run this audit with a live stack started, then re-run `make security-audit`, `make network-exposure-check` and targeted authenticated checks.
