# Network / Prod Verification

État de vérification du lot "exposition réseau / prod".

## Contrôles confirmés

### Traefik et publication réseau

- En production, [docker-compose.prod.yml](/home/gboileau/GG-Project/personal-cloud-infra/docker-compose.prod.yml) ne publie que :
  - `80:80`
  - `443:443`
- Le dashboard Traefik est servi sur `websecure` uniquement.
- Le dashboard Traefik applique `traefik-auth@file` par défaut en production.
- Dozzle est placé derrière le profil `ops` et n'expose aucun port hôte direct en prod (`ports: []`).

### Garde-fous applicatifs prod

- `FORCE_HTTPS=true` est défini en production.
- `STRICT_ORIGIN_CHECK=true` est désormais défini en production.
- `REQUIRE_ADMIN_MFA=true` est désormais défini en production.
- Le backend prod définit une allow-list CORS explicite.
- Les middlewares Traefik chargent :
  - headers de sécurité ;
  - rate-limits ;
  - limite de requêtes en vol.

### TLS et middlewares

- [tls-options.yml](/home/gboileau/GG-Project/personal-cloud-infra/traefik/dynamic/tls-options.yml) impose :
  - TLS >= 1.2 ;
  - `sniStrict: true`.
- [middlewares.yml](/home/gboileau/GG-Project/personal-cloud-infra/traefik/dynamic/middlewares.yml) définit :
  - `traefik-auth` ;
  - `security-headers` ;
  - `global-ratelimit` ;
  - `api-ratelimit` ;
  - `vault-auth-ratelimit` ;
  - `req-inflight`.

## Audits relancés

### `env_audit.sh`

Résultat observé :

- `PASS` sur `.env` et `.env.local`
- `PASS` sur `.env.prod`

### `network_exposure_check.sh`

Résultat observé :

- `status=pass`
- aucun port sensible non-loopback détecté

Le script a aussi été durci : il échoue maintenant explicitement s'il ne peut pas inspecter les sockets via `ss`, pour éviter un faux positif.

### `security_audit.sh`

Résultat observé :

- `PASS`

Le contrôle a bien été relancé avec accès Docker dans cette session.

## Modules optionnels

- Mailu est bien derrière le profil Compose `mail` et n'est donc pas lancé par défaut.
- Dozzle est bien derrière le profil `ops` et n'est donc pas lancé par défaut.
- Vaultwarden est maintenant derrière le profil Compose `vault` en prod et n'est donc plus lancé par défaut par `make up-prod`.

## Points encore ouverts

1. Scanner le repo pour secrets versionnés, clés ou tokens encore présents dans les fichiers de configuration.
