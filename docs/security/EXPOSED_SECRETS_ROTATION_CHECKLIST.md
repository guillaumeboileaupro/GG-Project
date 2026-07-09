# Exposed Secrets Rotation Checklist

Cette note sert de suite immediate au scan des secrets versionnes realise le `2026-07-09`.

Fichiers retires ou corriges dans le depot :

1. `personal-cloud-front/Untitled-1.yml`
2. `personal-cloud-infra/.env.local.example`

Important :

- la suppression du fichier courant ne retire pas les secrets de l'historique Git ;
- toute valeur reelle presente dans ces fichiers doit etre consideree comme compromise ;
- la rotation doit etre faite hors du repo, puis reportee dans les fichiers `.env` non versionnes correspondants.

## Priorite 1

Faire immediatement :

1. Revoquer le token GitHub personnel expose dans `personal-cloud-infra/.env.local.example`.
2. Regenerer le secret Google OAuth client si le `GOOGLE_CLIENT_SECRET` du fichier retire etait reellement actif.
3. Changer les secrets d'auth backend s'ils correspondent encore aux valeurs en production :
   - `JWT_SECRET`
   - `REFRESH_SECRET`
   - `SESSION_SECRET`
4. Changer le mot de passe root Mongo si la valeur retiree etait effective.
5. Changer le mot de passe Redis si la valeur retiree etait effective.

## Priorite 2

Faire ensuite :

1. Regenerer `MAILU_SECRET_KEY`.
2. Changer `MAILU_ADMIN_PASSWORD`.
3. Changer `SMTP_PASS` si reutilise.
4. Changer `ADMIN_PASSWORD` si reutilise.
5. Changer `TRAEFIK_DASHBOARD_PASS`.
6. Regenerer `GOOGLE_TOKEN_ENCRYPTION_SALT`.

## Validation apres rotation

1. Mettre a jour les fichiers non versionnes concerns :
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
