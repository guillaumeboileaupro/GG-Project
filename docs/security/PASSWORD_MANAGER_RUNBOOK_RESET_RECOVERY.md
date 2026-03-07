# Runbook - Reset Account + Recovery (Vaultwarden)

Date: 2026-03-06

## Purpose

Recover account access without data loss and with audit trace.

## Preconditions

- Admin account has MFA enabled.
- Latest encrypted backup exists.
- Weekly restore test is green.

## A) User lost MFA device

1. Admin logs into Vaultwarden (`/admin` if enabled, or organization admin flow).
2. Open `GG-Project` -> Members -> target user.
3. Force MFA reset for this user (remove 2FA methods).
4. User logs in with master password.
5. User re-enrolls TOTP/passkey immediately.
6. Record event in incident log (`docs/security/password-manager-admin-review-*.log`).

## B) User forgot master password

Vaultwarden cannot decrypt vault without master password.

1. Revoke old account access in organization.
2. Create replacement account and invite user.
3. Re-share required organization collections.
4. User restores entries from personal backup (if available).
5. Mark old account as disabled/removed.

## C) Suspected credential leak

1. Rotate impacted credentials immediately.
2. For technical secrets:

```bash
make password-manager-rotate-secrets
make restart
```

3. Rotate exposed entry passwords inside Vaultwarden.
4. Invalidate active sessions for impacted users.
5. Run log review:

```bash
make password-manager-admin-review
```

## D) Full vault recovery from backup

1. Validate encrypted backup:

```bash
make password-manager-restore-test
```

2. If host/volume is lost, restore from latest snapshot archive using infra runbook.
3. Start service:

```bash
make password-manager-up
```

4. Validate login + org collections + sample credential autofill.

## Incident closure checklist

- Root cause captured
- Credentials rotated
- MFA re-enabled
- Recovery tested
- Report stored in `docs/security/`
