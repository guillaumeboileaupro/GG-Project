# Password Manager Disaster Recovery Plan

Date: 2026-03-06
Scope: Vaultwarden container + volume + auth access continuity.

## Targets

- RPO: <= 24h (daily encrypted backup).
- RTO: <= 2h for local restore.

## Disaster scenarios

1. Single disk/host failure.
2. Corrupted Vaultwarden volume.
3. Accidental deletion of entries.
4. Admin account lockout.

## Required artifacts

- Encrypted backup snapshots (`docs/backups/*/full-snapshot.tar.gz.enc`).
- Backup encryption key (`.secrets/backup_encryption.key`) stored separately.
- Recovery runbook (`PASSWORD_MANAGER_RUNBOOK_RESET_RECOVERY.md`).

## Recovery procedure (host loss)

1. Recreate host + docker.
2. Restore repository + env files.
3. Restore Vaultwarden data volume from backup snapshot.
4. Start service:

```bash
make password-manager-up
```

5. Validate:
- admin login
- collections visibility
- one credential read
- one autofill test

## Recovery procedure (logical corruption)

1. Stop Vaultwarden.
2. Restore previous known-good snapshot into vault volume.
3. Start service and run smoke tests.
4. Rotate admin token if compromise suspected.

## Verification cadence

- Daily: encrypted backup cron.
- Weekly: restore smoke-test cron.
- Weekly: admin/auth log review.
- Annual: full DR simulation with timing.
