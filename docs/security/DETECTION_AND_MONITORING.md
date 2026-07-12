# Detection And Monitoring

Date: 2026-07-12
Scope: `GG-Project` root + `personal-cloud-api` + `personal-cloud-infra`

## Objectif

Documenter les événements sécurité réellement observables aujourd'hui, où ils sont stockés, et comment ils doivent être relus.

## Résumé

La chaîne de détection existe déjà, mais elle est hétérogène :

- événements sécurité structurés en base via `SecurityEventService` ;
- erreurs HTTP/process en JSONL via `ErrorLogService` ;
- rapports et logs d'audit écrits dans `docs/security/` par les scripts et crons ;
- signaux hôte (`fail2ban`, `ufw`) encore peu centralisés ;
- échecs OAuth encore majoritairement visibles dans les logs applicatifs Nest, pas dans un flux structuré unique ;
- service HTTP d'admin factice désormais journalisé dans un volume dédié et revu via rapport daté.

## 1. Journaux et preuves réellement produits aujourd'hui

### 1.1 Événements sécurité structurés

Source :

- `personal-cloud-api/src/main.ts`
- `personal-cloud-api/src/common/security.middleware.ts`
- `personal-cloud-api/src/auth/auth.service.ts`
- `personal-cloud-api/src/common/security-event.service.ts`

Chaîne :

1. le middleware sécurité ou le service d'auth construit un événement ;
2. `configureSecurityEventRecorder(...)` le branche sur `SecurityEventService` ;
3. l'événement est persisté en Mongo ;
4. il est consultable via `GET /admin/security-events`.

Événements déjà observables :

- `insecure_transport_blocked`
- `origin_check_failed`
- `rate_limit_hit`
- `auth_login_failed`
- `auth_login_failed_spike`
- `auth_login_blocked_disabled_account`
- `auth_admin_mfa_required`
- `auth_refresh_failed_no_active_token`
- `auth_refresh_reuse_detected`
- `auth_refresh_expired`

Conservation :

- TTL Mongo géré par `SecurityEventService.onModuleInit()`
- durée basée sur `appConfig.securityEventsTtlSec`
- défaut code : `15552000` secondes, soit `180 jours`

### 1.2 Logs d'erreurs HTTP et process

Source :

- `personal-cloud-api/src/common/error-logging.filter.ts`
- `personal-cloud-api/src/files/filters/multer-exception.filter.ts`
- `personal-cloud-api/src/main.ts`
- `personal-cloud-api/src/common/error-log.service.ts`

Chaîne :

1. une exception HTTP passe par `ErrorLoggingFilter` ;
2. une erreur upload passe par `MulterExceptionFilter` ;
3. une erreur process passe par `uncaughtExceptionMonitor` ou `unhandledRejection` ;
4. `ErrorLogService` écrit une ligne JSONL ;
5. l'admin peut relire via `GET /admin/error-logs` ou exporter via `GET /admin/error-logs/export`.

Emplacement :

- chemin piloté par `APP_ERROR_LOG_FILE_API_PATH`, `APP_ERROR_LOG_FILE`, `MAKE_ERROR_LOG_FILE`
- sinon fallback vers des chemins locaux comme `/tmp/gg-project/error-logs/errors.jsonl` ou `scripts/make/logs/errors.jsonl`

### 1.3 Rapports et logs d'audit déposés sur disque

Répertoire principal :

- `docs/security/`

Preuves déjà présentes ou prévues par scripts :

- `security-audit.log`
- `docker-autoupdate.log`
- `pentest-final-report.md`
- `pentest-final-report.sha256`
- `api-audit-prod.json`
- `front-audit-prod.json`
- `dast-report.json`
- `dast-report.sha256`
- `runtime-secrets/runtime-secret-rotation-*.log`
- futurs logs cron : `domain-dns-check.log`, `password-manager-monitor.log`, `password-manager-backup.log`, `password-manager-restore-test.log`

Cadences actuellement codées :

- `security-audit`: toutes les `30 min`
- `domain-dns-check`: toutes les `20 min` par défaut
- `docker-autoupdate`: tous les jours à `03:30`
- `password-manager-monitor`: toutes les `10 min`
- `password-manager-backup`: tous les jours à `02:20`
- `password-manager-restore-test`: le dimanche à `03:40`

### 1.4 Signaux hôte et reverse proxy

Sources actuelles :

- `fail2ban-client status`
- `systemctl is-active fail2ban`
- `ufw status`
- logs Docker / Traefik

État :

- l'outillage de durcissement existe ;
- `doctor.sh` sait déjà signaler l'état `fail2ban` ;
- il manque encore une centralisation ou une preuve datée systématique dans `docs/security/`.

### 1.5 Logs honeypot

Sources :

- `personal-cloud-infra/admin-console/admin_console.py`
- `scripts/security/admin_console_review.sh`
- `scripts/security/install_admin_console_review_cron.sh`

Chaîne :

1. un hit arrive sur le service `admin-console` ;
2. le serveur HTTP écrit un événement JSONL dans `/logs/admin-console.jsonl` ;
3. le volume Docker dédié `admin_console_logs` conserve ces traces ;
4. `make admin-console-review` génère un rapport daté sous `docs/security/admin-console-review-<UTC>.log` ;
5. `make admin-console-review-cron` permet une revue périodique automatique.

Événements observables :

- `http_probe`
- `admin_probe`
- `credential_probe`
- `health_probe`

## 2. Vérification des erreurs sensibles sans fuite de secrets

### Auth et admin

Constats :

- `AuthService` masque les emails via `safeEmail(...)`.
- `AuthService` assainit l'IP via `safeIp(...)`.
- les mots de passe, refresh tokens et secrets ne sont pas loggés.
- `auth_refresh_reuse_detected` ne journalise pas le token réutilisé, seulement le contexte utile (`userId`, `ip`, `requestId`, `userAgent`).
- le blocage MFA admin est tracé via `auth_admin_mfa_required`.

Conclusion : `PASS`

### Uploads

Constats :

- `MulterExceptionFilter` journalise le code d'erreur, le chemin, la méthode et le `requestId`.
- il ne journalise pas le contenu du fichier ni un payload binaire.

Conclusion : `PASS`

### Contact public / SMTP

Constats :

- `PublicContactService` convertit l'erreur SMTP en code fonctionnel `smtp_send_failed`.
- l'erreur transport brute n'est pas réinjectée dans la donnée stockée.

Conclusion : `PASS`

### OAuth

Constats :

- les échecs Google / Contacts / LinkedIn sont bien signalés via `logger.warn(...)`.
- ces échecs ne sont pas encore normalisés dans `SecurityEventService`.

Conclusion : `WARN`

## 3. Signaux minimums à surveiller

| Signal | Source actuelle | Support | État |
| --- | --- | --- | --- |
| Brute-force login | `auth_login_failed`, `auth_login_failed_spike` | Mongo `security_events` + `/admin/security-events` | `PASS` |
| Refus admin / MFA manquante | `auth_admin_mfa_required` | Mongo `security_events` + `/admin/security-events` | `PASS` |
| Réutilisation de refresh token | `auth_refresh_reuse_detected` | Mongo `security_events` + `/admin/security-events` | `PASS` |
| Requêtes hors origine autorisée | `origin_check_failed` | Mongo `security_events` + `/admin/security-events` | `PASS` |
| Dépassement rate-limit | `rate_limit_hit` | Mongo `security_events` + `/admin/security-events` | `PASS` |
| Transport HTTP non autorisé | `insecure_transport_blocked` | Mongo `security_events` + `/admin/security-events` | `PASS` |
| Upload refusé | `MulterError` | JSONL erreurs + `/admin/error-logs` | `PASS` |
| Échec OAuth | `logger.warn(...)` Google / Contacts / LinkedIn | logs applicatifs seulement | `WARN` |
| Ban `fail2ban` | hôte / `fail2ban-client status` | hôte uniquement | `WARN` |
| Accès honeypot | `admin-console` + revue JSONL | volume `admin_console_logs` + `docs/security/admin-console-review-<UTC>.log` | `PASS` |

## 4. Conservation et emplacement des preuves

### Conservation applicative

- `security_events` : TTL Mongo, cible par défaut `180 jours`
- `errors.jsonl` : rétention non automatisée observée dans le code, rotation à définir si volumétrie réelle

### Conservation des preuves sur disque

- les scripts sécurité écrivent dans `docs/security/`
- ce répertoire sert déjà de dépôt de rapports, logs de cron et artefacts signés
- les preuves doivent rester horodatées et append-only quand le format s'y prête

### Point faible actuel

- il n'y a pas encore de politique unique de purge/rotation pour tous les logs JSONL et `.log`

## 5. Preuves d'exécution attendues pour les audits cron

Pour considérer un audit périodique comme exploitable, il faut au minimum :

1. une trace horodatée dans `docs/security/*.log` ou un artefact daté ;
2. un statut lisible `PASS`, `WARN` ou `FAIL` ;
3. la commande ou le script identifiable ;
4. si échec, un message actionnable ;
5. si rapport signé, le hash associé (`.sha256`).

Preuves attendues par famille :

- `security-audit`: ligne appendée dans `docs/security/security-audit.log`
- `domain-dns-check`: ligne appendée dans `docs/security/domain-dns-check.log`
- `docker-autoupdate`: sortie appendée dans `docs/security/docker-autoupdate.log`
- `pentest-final`: rapport `md` + hash `sha256` + JSON bruts
- rotation secrets: log daté dans `docs/security/runtime-secrets/`
- backup/restore/monitoring password manager: logs dédiés dans `docs/security/`
- revue honeypot: `docs/security/admin-console-review-<UTC>.log`

## 6. Revue périodique recommandée

Cadence minimale :

- quotidienne :
  - `security-audit.log`
  - `docker-autoupdate.log`
  - nouveaux `auth_login_failed_spike`
  - nouveaux `auth_refresh_reuse_detected`
- hebdomadaire :
  - export `/admin/error-logs`
  - échecs OAuth récurrents
  - restore tests / backup logs
  - signaux `fail2ban`
  - tendances honeypot par IP / chemin
- mensuelle :
  - revue des tendances par IP / type d'événement
  - validation de la rétention et du volume des logs

Responsable recommandé :

- revue opérationnelle : admin technique
- validation des anomalies critiques : propriétaire du projet

## 7. Chaîne critique documentée

### Exemple A — brute-force login

1. tentative échouée sur `/auth/login`
2. `AuthService` émet `auth_login_failed`
3. `SecurityEventService` persiste l'événement
4. en cas de répétition, `auth_login_failed_spike` est ajouté
5. revue via `/admin/security-events`

### Exemple B — abus requêtes web

1. requête avec origine interdite ou dépassement rate-limit
2. `security.middleware.ts` émet `origin_check_failed` ou `rate_limit_hit`
3. stockage Mongo
4. revue via `/admin/security-events`

### Exemple C — erreur applicative ou upload refusé

1. exception HTTP ou `MulterError`
2. `ErrorLoggingFilter` ou `MulterExceptionFilter` écrit en JSONL
3. relecture via `/admin/error-logs`
4. export possible pour conservation ou investigation

## 8. Décisions pour la suite

1. Normaliser les échecs OAuth en événements structurés plutôt qu'en simples `logger.warn(...)`.
2. Ajouter une preuve datée `fail2ban` / `ufw` dans `docs/security/`.
3. Définir une rotation/archivage des `errors.jsonl` et des `.log`.
4. Brancher les futurs hits honeypot dans la même chaîne `événement -> preuve -> revue`.
