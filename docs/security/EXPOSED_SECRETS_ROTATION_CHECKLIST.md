# Exposed Secrets Rotation Checklist

Cette note sert de suite immediate au scan des secrets versionnes realise le `2026-07-09`.

Mise a jour du `2026-07-10` :

- rotation locale effectuee dans les fichiers runtime non versionnes pour :
  - `JWT_SECRET`
  - `REFRESH_SECRET`
  - `SESSION_SECRET`
  - `MONGO_INITDB_ROOT_PASSWORD`
  - `REDIS_PASSWORD`
  - `MAILU_SECRET_KEY`
  - `MAILU_ADMIN_PASSWORD`
  - `SMTP_PASS`
  - `ADMIN_PASSWORD`
  - `TRAEFIK_DASHBOARD_PASS`
  - `GOOGLE_TOKEN_ENCRYPTION_SALT`
- `GITHUB_API_TOKEN` a ete desactive localement (`not_configured`) ;
- la synchro Mongo a ete reappliquee sur le bon volume et validee par authentification ;
- le script `scripts/docker/mongo_fix_auth.sh` a ete corrige pour respecter `--env-file` lors de la resolution du volume Compose.

Fichiers retires ou corriges dans le depot :

1. `personal-cloud-front/Untitled-1.yml`
2. `personal-cloud-infra/.env.local.example`

Important :

- la suppression du fichier courant ne retire pas les secrets de l'historique Git ;
- toute valeur reelle presente dans ces fichiers doit etre consideree comme compromise ;
- la rotation doit etre faite hors du repo, puis reportee dans les fichiers `.env` non versionnes correspondants.

Automatisation locale disponible :

- `make runtime-secrets-rotate`
- `DRY_RUN=1 make runtime-secrets-rotate`

## Priorite 1

Faire immediatement :

1. Revoquer le token GitHub personnel expose dans `personal-cloud-infra/.env.local.example` s'il est encore actif cote GitHub.
2. Regenerer le secret Google OAuth client si le `GOOGLE_CLIENT_SECRET` du fichier retire etait reellement actif, puis reporter la nouvelle valeur dans les `.env` non versionnes.

## Priorite 2

Faire ensuite :

1. Forcer une reconnexion des utilisateurs si les secrets JWT/session n'ont pas encore ete pris en compte par un redemarrage.
2. Verifier les integrations Google apres changement du `GOOGLE_TOKEN_ENCRYPTION_SALT` et reauthentifier si besoin.
3. Verifier Mailu/SMTP au premier demarrage effectif du module `mail` avec les nouvelles valeurs.

## Validation apres rotation

1. Mettre a jour ou verifier les fichiers non versionnes concerns :
   - `personal-cloud-infra/.env`
   - `personal-cloud-infra/.env.local`
   - `personal-cloud-infra/.env.prod`
   - `personal-cloud-api/.env` si necessaire
2. Relancer :
   - `make env-audit`
   - `make up` ou `make up-prod` selon l'environnement
3. Invalider les sessions applicatives si `JWT_SECRET`, `REFRESH_SECRET` ou `SESSION_SECRET` changent.
4. Verifier les integrations externes apres rotation :
   - Google OAuth
   - SMTP / Mailu
   - dashboard Traefik

## Option forte

Si le depot a ete partage hors cercle strictement prive, planifier aussi un nettoyage d'historique Git apres la rotation, mais seulement apres confirmation que tous les secrets actifs ont ete remplaces.
