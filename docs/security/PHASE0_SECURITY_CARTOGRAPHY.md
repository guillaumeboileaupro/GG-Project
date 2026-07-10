# Phase 0 - Cartographie de securite

Etat de reference observe le `2026-07-10`.

Objectif : disposer d'une vue exploitable des surfaces exposees avant d'attaquer de nouveaux tests ou durcissements.

## Routes exposees

### Public sans authentification

- `POST /auth/register`
- `POST /auth/login`
- `POST /auth/refresh`
- `POST /auth/forgot/request`
- `POST /auth/forgot/confirm`
- `GET /health`
- `GET /public/contact`
- `POST /public/contact`
- `GET /s/:token`
- `GET /s/:token/download`
- `GET /s/:token/image`
- `GET /s/:token/album/:imageId/image`
- `GET /s/:token/album/:imageId/thumbnail`
- `GET /cv/github`
- `GET /public/cv/github`
- `GET /cv/hal`
- `GET /public/cv/hal`
- `GET /cv/thesis`
- `GET /public/cv/thesis`
- `GET /cv/profile-json`
- `GET /public/cv/profile-json`
- `GET /cv/latest`
- `GET /public/cv/latest`
- `GET /cv/:slug`
- `GET /public/cv/:slug`
- `GET /public/orcid/works`
- `GET /public/orcid/profile`
- `GET /auth/google/callback`
- `GET /contacts/google/callback`
- `GET /cv/linkedin/callback`

### Authentifie utilisateur

Prefixes proteges par `JwtAuthGuard` sur tout ou partie du controller :

- `/albums`
- `/acl`
- `/auth/logout`
- `/auth/me`
- `/auth/mfa/*`
- `/calendar/birthdays`
- `/calendar/events`
- `/calendar/notes`
- `/calendar/search`
- `/contacts`
- `/contacts/google/start|status|sync|disconnect`
- `/cv` hors endpoints helper admin
- `/drive`
- `/files/*`
- `/google/calendar`
- `/google/drive`
- `/google/gmail`
- `/google/people`
- `/groups`
- `/mail`
- `/memberships`
- `/monitoring`
- `/notes`
- `/photos`
- `/raw/presets`
- `/security`
- `/settings`
- `/shares`
- `/storage`
- `/vault`
- `/weather`
- `/welcome`
- `/me`
- `/account`

### Admin

Routes protegees par `JwtAuthGuard + AdminOnlyGuard` :

- tout `/admin/*`
- `/cv/helper/profile`
- `/cv/helper/profile/validate`
- `/cv/helper/profile`
- `/cv/helper/parse-linkedin-zip`

## Controllers publics et prives

### Publics ou partiellement publics

- [auth.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/auth/auth.controller.ts)
- [health.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/health/health.controller.ts)
- [public-contact.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/public-contact/public-contact.controller.ts)
- [public-shares.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/shares/public-shares.controller.ts)
- [cv-public.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/cv/cv-public.controller.ts)
- [oauth.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/mail/oauth.controller.ts)
- [contacts-google.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/contacts/contacts-google.controller.ts)
- [cv-linkedin.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/cv/cv-linkedin.controller.ts)

### Prives utilisateur

- `albums`, `acl`, `calendar/*`, `contacts`, `cv`, `drive`, `files`, `groups`, `mail`, `memberships`, `monitoring`, `notes`, `photos`, `settings`, `shares`, `storage`, `vault`, `weather`, `welcome`

### Admin

- [admin.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/admin/admin.controller.ts)
- endpoints helper admin dans [cv.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/cv/cv.controller.ts)

## Guards et strategies auth

- [jwt-auth.guard.ts](/home/gboileau/GG-Project/personal-cloud-api/src/auth/jwt-auth.guard.ts)
- [refresh-auth.guard.ts](/home/gboileau/GG-Project/personal-cloud-api/src/auth/refresh-auth.guard.ts)
- [admin.guard.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/admin.guard.ts)
- [csrf.guard.ts](/home/gboileau/GG-Project/personal-cloud-api/src/mail/csrf.guard.ts)
- [jwt.strategy.ts](/home/gboileau/GG-Project/personal-cloud-api/src/auth/jwt.strategy.ts)
- [refresh.strategy.ts](/home/gboileau/GG-Project/personal-cloud-api/src/auth/refresh.strategy.ts)
- [security.middleware.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/security.middleware.ts)

## Services qui manipulent des fichiers

- [files.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/files/files.service.ts)
- [storage.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/storage/storage.service.ts)
- [drive.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/drive/drive.service.ts)
- [shares.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/shares/shares.service.ts)
- [photos.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/photos/photos.service.ts)
- [raw-develop.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/photos/raw-develop.service.ts)
- [export.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/settings/export.service.ts)

## Services qui manipulent secrets, tokens ou donnees personnelles

- [auth.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/auth/auth.service.ts)
- [users.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/users/users.service.ts)
- [security.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/settings/security.service.ts)
- [google.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/mail/google.service.ts)
- [google-contacts.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/contacts/google-contacts.service.ts)
- [gmail.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/mail/gmail.service.ts)
- [mail-accounts.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/mail/mail-accounts.service.ts)
- [vault.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/vault/vault.service.ts)
- [vaultwarden-bridge.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/vault/vaultwarden-bridge.service.ts)
- [public-contact.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/public-contact/public-contact.service.ts)
- [cv.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/cv/cv.service.ts)
- [security-event.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/security-event.service.ts)
- [error-log.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/error-log.service.ts)

## Fichiers de configuration et exposition

### API

- [main.ts](/home/gboileau/GG-Project/personal-cloud-api/src/main.ts)
- [config.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/config.ts)
- [security.middleware.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/security.middleware.ts)
- [jest.config.js](/home/gboileau/GG-Project/personal-cloud-api/jest.config.js)
- [personal-cloud-api/.env](/home/gboileau/GG-Project/personal-cloud-api/.env)

### Infra / Docker / Traefik

- [docker-compose.yml](/home/gboileau/GG-Project/personal-cloud-infra/docker-compose.yml)
- [docker-compose.local.yml](/home/gboileau/GG-Project/personal-cloud-infra/docker-compose.local.yml)
- [docker-compose.prod.yml](/home/gboileau/GG-Project/personal-cloud-infra/docker-compose.prod.yml)
- [middlewares.yml](/home/gboileau/GG-Project/personal-cloud-infra/traefik/dynamic/middlewares.yml)
- [tls-options.yml](/home/gboileau/GG-Project/personal-cloud-infra/traefik/dynamic/tls-options.yml)
- [personal-cloud-infra/.env](/home/gboileau/GG-Project/personal-cloud-infra/.env)
- [personal-cloud-infra/.env.local](/home/gboileau/GG-Project/personal-cloud-infra/.env.local)
- [personal-cloud-infra/.env.prod](/home/gboileau/GG-Project/personal-cloud-infra/.env.prod)
- [Makefile](/home/gboileau/GG-Project/Makefile)

## Services optionnels exposables

- Google OAuth / Gmail / Calendar / Drive / Contacts
  fichiers: `src/mail/google*.ts`, `src/contacts/google-contacts.service.ts`
- Vaultwarden
  fichiers: `src/vault/*`, Compose profil prod `vault`
- Mailu
  Compose profil `mail`
- Photo AI
  fichiers: `src/photos/photo-ai.service.ts`, service `photo-ai` Docker
- Monitoring / Dozzle
  `src/monitoring/*`, Compose profil `ops`

## Zones critiques

- Authentification et session: `/auth/*`, `jwt.strategy`, `refresh.strategy`, cookies refresh
- Administration: `/admin/*`, endpoints helper CV admin
- Fichiers et stockage: `/files`, `/storage`, `/drive`, `/shares`, `/photos`
- Secrets externes: Google OAuth, Vaultwarden, Mailu, SMTP, Traefik
- Exposition publique: `/public/contact`, `/s/:token*`, `/cv*`, callbacks OAuth

## Fichiers a tester en premier

- [security.middleware.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/security.middleware.ts)
- [admin.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/admin/admin.controller.ts)
- [users.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/users/users.service.ts)
- [vault.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/vault/vault.service.ts)
- [mail/google.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/mail/google.service.ts)
- [calendar.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/calendar/calendar.service.ts)
- [contacts/google-contacts.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/contacts/google-contacts.service.ts)
- [gmail.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/mail/gmail.service.ts)
- [settings/security.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/settings/security.service.ts)

## Commandes de validation

```bash
cd personal-cloud-api && npm test -- --runInBand
cd personal-cloud-api && npm run test:cov -- --runInBand
make env-audit
make security-audit
make network-exposure-check
make backup-create
make backup-restore-test
```

## Conclusion operationnelle

La session suivante peut repartir directement sur un lot de tests ou de durcissement sans refaire l'inventaire :

- surface publique principale : `auth`, `public/contact`, `shares publics`, `cv public`, callbacks OAuth ;
- surface admin principale : `admin/*` et helper CV admin ;
- surface a plus fort risque de fuite ou d'elevation : `storage`, `drive`, `shares`, `vault`, `mail`, `users`, `security`.
