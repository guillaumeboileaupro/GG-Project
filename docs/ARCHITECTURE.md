# Architecture de GG-Project

Ce document donne la vue d'ensemble par diagrammes. Le détail des règles de code (garde JWT global, modèle d'autorisation, abstraction du stockage, pagination, routage du front) est dans [`CLAUDE.md`](../CLAUDE.md) et [`AUTHORIZATION_MODEL.md`](AUTHORIZATION_MODEL.md) ; il n'est pas recopié ici.

État vérifié le 2026-12-24 sur `main` (GG-Project 48a71ec, GG-Infra fc45269). Chaque élément porte son niveau de preuve : **CI PASS** (vérifié automatiquement à chaque modification), **INTEGRATION PASS** (vérifié par le test de pile Compose), **LU** (déduit de la configuration ou du code, non exécuté).

## 1. Dépôts et dépendances de construction

```mermaid
flowchart LR
  subgraph root["GG-Project (dépôt racine)"]
    make["Makefile, scripts/, docs/, CI"]
    ai["GG-AI<br/>FastAPI + PyTorch<br/>(répertoire suivi directement)"]
  end
  shared["GG-Shared<br/>contrats TypeScript<br/>(sous-module)"]
  api["GG-API<br/>NestJS 11<br/>(sous-module)"]
  front["GG-Front<br/>Angular 19<br/>(sous-module)"]
  infra["GG-Infra<br/>Compose, Traefik, nginx<br/>(sous-module)"]

  shared -- "file:../GG-Shared (dist/)" --> api
  shared -- "file:../GG-Shared (dist/)" --> front
  infra -- "construit l'image depuis GG-API/Dockerfile" --> api
  infra -- "construit l'image depuis front.Dockerfile" --> front
  root -. "pointeurs de sous-modules" .-> shared & api & front & infra
```

- GG-Shared doit être construit (`npm run build`) avant GG-API et GG-Front, en local comme dans les images Docker. **CI PASS** (jobs `api` et `front`), **INTEGRATION PASS** (images construites par le test de pile).
- Un commit dans un sous-module n'atteint `main` qu'après la mise à jour du pointeur dans GG-Project.
- GG-AI n'a ni tests ni CI ; il ne fait pas partie de la pile de production. **LU**.

## 2. Topologie d'exécution (production et démonstrateur)

Fichiers : `GG-Infra/docker-compose.yml` + `docker-compose.prod.yml` (+ `docker-compose.demo.yml` pour le démonstrateur). Les réseaux et les volumes de données sont déclarés `external` : ils sont créés par `scripts/docker/prod_up.sh` ou `GG-Infra/scripts/demo-resources.sh`.

```mermaid
flowchart TB
  user(["Navigateur"])
  subgraph net_traefik["réseau traefik"]
    traefik["Traefik v3.8.3<br/>:80 → redirection :443<br/>TLS : ACME (Let's Encrypt)"]
    front["front<br/>nginx + bundle Angular"]
  end
  subgraph net_internal["réseau internal"]
    api["api<br/>NestJS :3000"]
    worker["worker<br/>node dist/worker.js"]
    mongo[("MongoDB 7")]
    redis[("Redis 7")]
    proxy["docker-socket-proxy<br/>lecture seule"]
  end
  sock[["/var/run/docker.sock"]]

  user -- "HTTPS DOMAIN_BASE" --> traefik
  traefik -- "Host(DOMAIN_BASE)" --> front
  traefik -- "Host(api.DOMAIN_BASE)<br/>ou DOMAIN_BASE/api" --> api
  api --> mongo
  api --> redis
  worker --> redis
  api --> proxy
  worker --> proxy
  proxy --> sock
  traefik -. "monte le socket directement" .-> sock
```

| Service | Toujours présent | Profil optionnel | Preuve |
| --- | --- | --- | --- |
| traefik, front, api, mongo, redis, docker-proxy | oui | — | **INTEGRATION PASS** (démonstrateur) |
| worker | oui en production | absent du démonstrateur | **LU** |
| dozzle (journaux) | non | `ops` | **LU** |
| vaultwarden | non | `vault` | **LU** |
| Mailu (smtp, imap, webmail…) | non | `mail` | **LU** |
| GG-AI (`photo-ai`) | non | pile locale seulement (`docker-compose.local.yml`, 127.0.0.1) | **LU** |

Points à connaître :

- Le diagramme simplifie les réseaux : `api` est aussi rattachée aux réseaux `traefik` (pour être routée) et `vault` ; `front` n'est que sur `traefik`, MongoDB et Redis que sur `internal`. **LU**.
- La sonde de santé de l'API envoie `X-Forwarded-Proto: https`, sans quoi `FORCE_HTTPS` (obligatoire en production) répond 308 et Traefik n'achemine pas vers un conteneur non sain. **INTEGRATION PASS**.
- L'option TLS `default` impose `sniStrict` : un nom sans certificat est refusé à la poignée de main. En production, ACME fournit les certificats. **INTEGRATION PASS** (avec un certificat de test).
- Traefik monte `/var/run/docker.sock` directement alors qu'un proxy en lecture seule existe pour l'API et le worker : à examiner dans l'audit de sécurité. **LU**.

## 3. Authentification et session

```mermaid
sequenceDiagram
  autonumber
  participant B as Navigateur (GG-Front)
  participant A as GG-API
  participant M as MongoDB
  B->>A: POST /auth/register (Origin autorisée)
  A->>M: utilisateur créé, isActive=false
  A-->>B: 401 « Account pending admin approval »
  Note over A,M: un administrateur active le compte
  B->>A: POST /auth/login
  A-->>B: 201 jeton d'accès (corps) + cookie pc_rt (httpOnly, SameSite=Strict)
  B->>A: GET /auth/me (Authorization: Bearer)
  A-->>B: 200 profil
  B->>A: POST /auth/refresh (cookie pc_rt + x-xsrf-token)
  A-->>B: nouveau jeton d'accès
  B->>A: requête d'une origine non autorisée
  A-->>B: 403
```

- Toutes les routes exigent un JWT sauf celles marquées `@Public()` (garde global). Les méthodes non sûres exigent le jeton CSRF (cookie `pc_csrf` + en-tête `x-xsrf-token`), sauf une liste explicite dans `GG-API/src/common/security.middleware.ts` (login, register, mot de passe oublié, callbacks OAuth Google et LinkedIn, rendu et export RAW des photos).
- Le jeton d'accès reste en mémoire côté front ; le refresh token n'apparaît jamais dans le corps de réponse.
- Étapes 1 à 7 et la réponse 403 : **INTEGRATION PASS** (l'activation est simulée en base pour l'utilisateur de test). Rafraîchissement (rotation, détection de réutilisation, expiration) et MFA administrateur : **CI PASS** par les tests unitaires de `GG-API/src/auth/`, non couverts par le test de pile.

## 4. Intégration continue

```mermaid
flowchart LR
  pr["Pull request ou push sur main"] --> mono & cv & smoke
  subgraph mono["Monorepo CI"]
    s["shared : audit des types,<br/>lanceur local, build, lint, tests"]
    a["api : build, lint,<br/>tests + couverture"]
    f["front : build, lint,<br/>tests Karma + couverture CV"]
  end
  cv["CV Agent API CI<br/>tests ciblés 95 %, image API,<br/>graphes Compose"]
  smoke["Compose smoke test<br/>(si un sous-module ou le test change)<br/>pile démo, 26 contrôles HTTP,<br/>redémarrages"]
```

- Actions épinglées par SHA, permissions `contents: read`, aucun secret requis. Artefacts de diagnostic uniquement en cas d'échec, conservés 3 jours. Voir [`CI_CD_AUDIT.md`](CI_CD_AUDIT.md).
- Le test de pile (`scripts/testing/compose-smoke/`) utilise des secrets aléatoires, un domaine réservé `.test`, un certificat auto-signé d'un jour, des ports liés à 127.0.0.1, et supprime ses volumes en fin d'exécution.
- La CI ne vérifie pas que les champs des DTO de GG-Shared sont réellement échangés à l'exécution ; la variante PWA du front et GG-AI ne sont pas construites en CI.
