# Password Manager Hardening - Weekly/Annual Operations

Date: 2026-03-06

## Weekly checklist

1. Review auth/admin logs:

```bash
make password-manager-admin-review
```

2. Check monitoring baseline:

```bash
make password-manager-monitor
```

3. Validate restore path:

```bash
make password-manager-restore-test
```

4. If maintenance window is open, rotate technical secrets:

```bash
make password-manager-rotate-secrets
make restart
```

## Double validation (admin-sensitive actions)

Sensitive actions requiring dual approval:

- technical secret rotation
- vault restore on production
- member role elevation to admin/owner

Recommended process:

- approval 1: owner account
- approval 2: manager account
- both approvals recorded in ticket/change log before execution

## Annual checklist

- full disaster-recovery simulation (host loss scenario)
- master secret + admin token rotation dry-run and production execution
- TLS certificate validity/renewal validation
- targeted internal auth/coffre penetration test and report

## Evidence location

Store generated evidence in `docs/security/` with date/time in file name.
