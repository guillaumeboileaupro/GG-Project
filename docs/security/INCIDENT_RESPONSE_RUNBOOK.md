# Incident Response Runbook

Date: 2026-07-12
Scope: `GG-Project` root + `personal-cloud-api` + `personal-cloud-front` + `personal-cloud-infra`

## Objectif

Donner un ordre d'action court et reproductible pour :

- contenir ;
- journaliser ;
- tourner les accès ;
- restaurer ;
- valider ;
- clôturer.

## Ordre prioritaire

Ordre obligatoire sauf raison documentée :

1. Contenir l'exposition active.
2. Conserver les preuves minimales.
3. Tourner ou révoquer les secrets et accès compromis.
4. Restaurer les composants ou données si nécessaire.
5. Valider le retour à un état sain.

## Règles générales

- ne pas effacer les preuves avant collecte minimale ;
- ne jamais copier de secret réel dans le rapport d'incident ;
- dater toutes les actions en UTC ;
- préférer une coupure plus large mais sûre à un maintien en ligne non maîtrisé ;
- si le doute porte sur l'hôte complet, considérer les sessions et tokens comme compromis.

## Gravité simplifiée

### `SEV-1`

- compromission admin confirmée ;
- secret runtime critique exposé encore actif ;
- suspicion de compromission Vaultwarden ;
- altération ou exfiltration de données plausible ;
- accès non autorisé toujours en cours.

### `SEV-2`

- fuite de token externe sans preuve d'usage ;
- anomalie auth répétée ;
- corruption partielle d'un service sans compromission confirmée.

### `SEV-3`

- incident contenu ;
- besoin de rotation ou de restauration préventive ;
- test de reprise ou anomalie mineure.

## Preuve minimale à conserver

Créer un dossier d'incident sous :

```text
docs/security/incidents/<UTC_TIMESTAMP>_<slug>/
```

Y conserver au minimum :

1. un `summary.md` avec horodatage UTC, personne déclenchante, portée et hypothèse initiale ;
2. les exports ou copies des preuves disponibles :
   - `/admin/security-events`
   - `/admin/error-logs`
   - `docs/security/*.log` pertinents
   - `password-manager-admin-review-*.log` si Vaultwarden est concerné ;
3. l'identifiant du snapshot utilisé si une restauration a lieu ;
4. les commandes exécutées et leur résultat synthétique ;
5. la liste des secrets tournés, sans leur valeur ;
6. les validations finales :
   - `make env-audit`
   - `make security-audit`
   - `make network-exposure-check`
   - tests de login / API / restore concernés.

## Triage commun - 15 premières minutes

1. Ouvrir un dossier d'incident daté dans `docs/security/incidents/`.
2. Noter :
   - service touché ;
   - date/heure UTC ;
   - signal de départ ;
   - hypothèse (`secret`, `admin`, `vaultwarden`, `restore`, `oauth`, `host`).
3. Exporter ou copier les preuves déjà présentes :
   - `docs/security/security-audit.log`
   - `docs/security/pentest-final-report.md`
   - `docs/security/domain-dns-check.log` si pertinent
   - `docs/security/docker-autoupdate.log` si pertinent.
4. Si l'exposition est encore active, couper en priorité :
   - `make down-prod`
   - ou, si l'environnement n'est pas la prod, l'orchestration équivalente locale.
5. Ne redémarrer qu'après décision sur la rotation ou la restauration.

## Playbook A - Compromission secrets / token / OAuth

Cas typiques :

- `JWT_SECRET`, `REFRESH_SECRET`, `SESSION_SECRET` soupçonnés compromis ;
- `GITHUB_API_TOKEN`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_TOKEN_ENCRYPTION_SALT` exposés ;
- token OAuth ou refresh token réutilisé ;
- signal `auth_refresh_reuse_detected`.

### A1. Contenir

1. Stopper la stack exposée si un usage actif est suspecté :

```bash
make down-prod
```

2. Conserver les preuves applicatives :
   - événements sécurité ;
   - error logs ;
   - traces de rotation précédentes dans `docs/security/runtime-secrets/`.

### A2. Tourner / révoquer

1. Pour les secrets runtime locaux :

```bash
make runtime-secrets-rotate
```

2. Pour une rotation forcée hors fenêtre :

```bash
FORCE_ROTATION=1 make runtime-secrets-rotate
```

3. Pour les secrets externes, suivre et clôturer :
   - [EXPOSED_SECRETS_ROTATION_CHECKLIST.md](/home/gboileau/GG-Project/docs/security/EXPOSED_SECRETS_ROTATION_CHECKLIST.md)

Actions minimales attendues :

- révoquer le token GitHub s'il existe encore ;
- régénérer `GOOGLE_CLIENT_SECRET` si réel ;
- revalider Google OAuth après changement de `GOOGLE_TOKEN_ENCRYPTION_SALT` ;
- invalider les sessions si les secrets JWT/session changent.

### A3. Redémarrer et valider

```bash
make env-audit
make up-prod
make network-exposure-check
```

Valider ensuite :

- login utilisateur ;
- refus des anciens tokens ;
- reconnect OAuth si applicable ;
- dashboard Traefik / SMTP / Mailu si concernés.

## Playbook B - Compromission admin

Cas typiques :

- compte admin API suspect ;
- MFA admin absente ou contournée ;
- modification admin non expliquée ;
- événements `auth_admin_mfa_required` ou connexions anormales répétées.

### B1. Contenir

1. Couper l'accès exposé si le compte admin semble actif côté attaquant :

```bash
make down-prod
```

2. Sauvegarder immédiatement :
   - `/admin/security-events`
   - `/admin/error-logs`
   - dernier état des logs d'authentification.

### B2. Assainir les accès

1. Révoquer les sessions si le périmètre est applicatif et qu'un redémarrage/rotation est décidé.
2. Vérifier les comptes techniques et le bootstrap admin :
   - `BOOTSTRAP_ADMIN_ENABLED`
   - `ADMIN_EMAIL`
   - `REQUIRE_ADMIN_MFA`
3. Si doute sur les secrets liés à l'admin, enchaîner le playbook A.
4. Si le compte admin pivotait vers Vaultwarden, enchaîner aussi le playbook C.

### B3. Valider

```bash
make env-audit
make security-audit
```

Contrôles manuels minimum :

- un login admin légitime fonctionne ;
- la MFA est exigée ;
- aucun compte dormant non justifié ne reste actif ;
- aucun accès admin anormal ne réapparaît dans les logs après remise en ligne.

## Playbook C - Compromission Vaultwarden

Cas typiques :

- soupçon d'accès non autorisé au coffre ;
- admin token Vaultwarden exposé ;
- volume `vaultwarden_data` corrompu ;
- auth/admin review anormale.

### C1. Contenir

1. Couper l'accès du password manager :

```bash
make down-prod
```

2. Lancer une revue rapide des logs admin/auth si le conteneur est encore disponible :

```bash
make password-manager-admin-review
```

3. Conserver le rapport produit dans le dossier incident.

### C2. Tourner / assainir

1. Si le secret est technique ou l'admin token est suspect :

```bash
make password-manager-rotate-secrets
```

2. Vérifier ensuite la politique `.env` :

```bash
make env-audit
```

3. Si la compromission est logique mais pas destructive, réinitialiser les accès selon :
   - [PASSWORD_MANAGER_RUNBOOK_RESET_RECOVERY.md](/home/gboileau/GG-Project/docs/security/PASSWORD_MANAGER_RUNBOOK_RESET_RECOVERY.md)

### C3. Restaurer si nécessaire

1. Tester la dernière sauvegarde :

```bash
make password-manager-restore-test
```

2. Si perte logique ou corruption confirmée, appliquer le plan :
   - [PASSWORD_MANAGER_DISASTER_RECOVERY_PLAN.md](/home/gboileau/GG-Project/docs/security/PASSWORD_MANAGER_DISASTER_RECOVERY_PLAN.md)

3. Redémarrer ensuite :

```bash
make password-manager-up
```

### C4. Valider

- login admin ;
- visibilité des collections ;
- lecture d'un secret témoin ;
- revue des logs post-redémarrage.

## Playbook D - Restauration applicative et stockage

Cas typiques :

- corruption Mongo ;
- suppression de données ;
- perte volume stockage ;
- perte volume Vaultwarden ;
- host perdu.

### D1. Vérifier les sauvegardes

```bash
make backup-create
make backup-restore-test
make backup-restore-volume-test
```

Portée et limites :

- voir [BACKUP_RESTORE_SCOPE.md](/home/gboileau/GG-Project/docs/security/BACKUP_RESTORE_SCOPE.md)

### D2. Cas Mongo auth cassée

Utiliser le correctif dédié :

```bash
make mongo-fix-auth
```

Puis :

```bash
make env-audit
make up-prod
```

### D3. Cas restauration de données applicatives

Ordre recommandé :

1. valider le snapshot ;
2. restaurer la base ou le volume sur emplacement de test d'abord ;
3. documenter le snapshot exact utilisé ;
4. seulement ensuite replacer le service en ligne.

### D4. Valider

- API répond ;
- authentification fonctionne ;
- données critiques présentes ;
- partages/stockage lisibles ;
- `make network-exposure-check` reste vert ;
- un backup restore smoke-test reste reproductible.

## Fermeture d'incident

Avant clôture, vérifier :

1. cause probable documentée ;
2. secrets tournés ou explicitement exclus ;
3. restauration validée si applicable ;
4. preuves minimales archivées ;
5. mesures de suivi listées avec priorité `P1/P2/P3`.

## Commandes de référence

```bash
make down-prod
make up-prod
make env-audit
make security-audit
make network-exposure-check
make runtime-secrets-rotate
make backup-create
make backup-restore-test
make backup-restore-volume-test
make mongo-fix-auth
make password-manager-admin-review
make password-manager-rotate-secrets
make password-manager-restore-test
make password-manager-up
```
