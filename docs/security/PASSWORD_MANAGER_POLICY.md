# Password Manager Policy (GG-Project)

Date: 2026-03-06
Scope: Vaultwarden self-host (`GG-Project` organization) + technical secrets used by infra/API/front.

## 1) User credential policy

- Master passphrase: minimum 20 characters (recommended: 5+ random words).
- Generated passwords for entries: minimum 24 characters.
- Character classes required: uppercase, lowercase, digits, symbols.
- Reuse rule: no password reuse across entries.
- Sensitive entries (infra/api/admin): owner = organization, not personal vault.

## 2) Rotation policy

- Shared/service credentials (`infra/api/front/share`): rotate every 90 days.
- High-impact secrets (`JWT_SECRET`, `REFRESH_SECRET`, `SESSION_SECRET`, `VAULTWARDEN_ADMIN_TOKEN`): rotate in maintenance window.
- Emergency rotation trigger: compromise suspicion, lost device, leaked token, admin departure.

## 3) MFA and passkeys

- MFA required for admin accounts.
- Passkeys must be enabled on compatible clients/accounts.
- Recovery code must be stored outside the same vault (offline backup).

## 4) Operational controls

- Public signups disabled after onboarding (`VAULTWARDEN_SIGNUPS_ALLOWED=false`).
- Encrypted backup daily.
- Restore smoke-test scheduled weekly.
- Monitoring active: uptime + auth error rate + disk usage.
- Fail2ban enabled for auth abuse (when host hardening is enabled).

## 5) Execution commands

```bash
make password-manager-policy-audit
make password-manager-backup-key-init
make password-manager-backup-encrypted
make password-manager-backup-cron
make password-manager-restore-test
make password-manager-restore-cron
make password-manager-monitor
make password-manager-monitor-cron
make password-manager-fail2ban
```
