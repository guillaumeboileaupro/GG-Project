# Attack Surface Review

Date de revue initiale : `2026-07-12`

## Objectif

Donner une vue exploitable de la surface d'attaque de `GG-Project`, en distinguant :

- exposition publique Internet ;
- exposition via authentification utilisateur ;
- exposition via privilèges admin ;
- dépendances externes et modules optionnels ;
- chemins d'escalade réalistes.

Cette revue s'appuie sur :

- `docs/security/PHASE0_SECURITY_CARTOGRAPHY.md`
- `docs/security/NETWORK_PROD_VERIFICATION.md`
- `personal-cloud-infra/docker-compose.prod.yml`

## Résumé exécutif

Surface publique principale :

- front web sur `${DOMAIN_BASE}` et `www.${DOMAIN_BASE}`
- API sur `api.${DOMAIN_BASE}` et sur le préfixe `/api`
- dashboard Traefik sur `traefik.${DOMAIN_BASE}` protégé
- callbacks OAuth publics
- routes publiques fonctionnelles :
  - `auth`
  - `public/contact`
  - partages publics
  - CV public

Surface optionnelle activable :

- Vaultwarden sur `vault.${DOMAIN_BASE}` via profil `vault`
- Dozzle sur `logs.${DOMAIN_BASE}` via profil `ops`
- Mail web sur `mail.${DOMAIN_BASE}`

Conclusion opérationnelle :

- la surface primaire est web et reverse-proxy ;
- l'attaque la plus plausible commence par endpoints publics, auth, callbacks OAuth ou exposition involontaire d'un module ;
- les modules optionnels restent un risque de configuration plus qu'un risque de code par défaut.

## Points d'entrée publics web et API

### Exposition réseau prod

Ports hôte publiés en production :

- `80/tcp`
- `443/tcp`

Ces ports sont publiés par Traefik uniquement.

Contrôles observés :

- redirection `web -> websecure`
- dashboard Traefik non `insecure`
- `exposedByDefault=false` côté provider Docker

### Hôtes / routes Internet principaux

- `${DOMAIN_BASE}`
  - front principal
  - API aussi accessible via préfixe `/api`
- `www.${DOMAIN_BASE}`
  - front principal
  - API aussi accessible via préfixe `/api`
- `api.${DOMAIN_BASE}`
  - backend API
- `traefik.${DOMAIN_BASE}`
  - dashboard Traefik, protégé

### Hôtes / routes optionnels

- `vault.${DOMAIN_BASE}`
  - Vaultwarden
  - activable via profil Compose `vault`
- `logs.${DOMAIN_BASE}`
  - Dozzle
  - activable via profil `ops`
- `mail.${DOMAIN_BASE}`
  - interface web Mailu

## Routes publiques, auth, admin et upload

### Public sans authentification

Endpoints à considérer comme surface d'attaque immédiate :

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
- `GET /cv/*`
- `GET /public/cv/*`
- `GET /public/orcid/*`
- `GET /auth/google/callback`
- `GET /contacts/google/callback`
- `GET /cv/linkedin/callback`

Risques associés :

- brute-force auth ;
- enumeration via auth/forgot ;
- abus de `public/contact` ;
- fuite via partage public ;
- injection ou détournement sur callbacks OAuth ;
- scraping de données publiques CV / ORCID.

### Authentifié utilisateur

Zones protégées, mais critiques après compromission d'un compte :

- `/auth/logout`
- `/auth/me`
- `/auth/mfa/*`
- `/contacts/*`
- `/drive`
- `/files/*`
- `/mail`
- `/notes`
- `/photos`
- `/shares`
- `/storage`
- `/vault`
- `/settings`
- `/security`
- `/monitoring`
- `/me`
- `/account`

Risques associés :

- accès croisé ;
- élévation latérale ;
- abus upload ;
- exfiltration de données ;
- pivot via intégrations externes.

### Admin

Surface à plus haut impact :

- `/admin/*`
- `/cv/helper/profile`
- `/cv/helper/profile/validate`
- `/cv/helper/parse-linkedin-zip`

Risques associés :

- élévation de privilège ;
- fuite de secrets ou métadonnées sensibles ;
- actions destructrices ;
- import / parsing de données externes avec fort impact.

### Uploads et contenu utilisateur

Points à surveiller particulièrement :

- `/files/*`
- `/storage`
- `/photos`
- imports ZIP / CV helper admin

Risques associés :

- path traversal ;
- archive piégée ;
- surcharge stockage ;
- MIME inattendu ;
- contournement d'isolation.

## Ports réellement exposés et profils optionnels

### Exposé en continu

- `80/tcp` par Traefik
- `443/tcp` par Traefik

### Exposé via routage web sécurisé

- `traefik.${DOMAIN_BASE}`
- `api.${DOMAIN_BASE}`
- `${DOMAIN_BASE}` et `www.${DOMAIN_BASE}`
- `mail.${DOMAIN_BASE}`

### Exposé seulement si profil activé

- `vault.${DOMAIN_BASE}` via profil `vault`
- `logs.${DOMAIN_BASE}` via profil `ops`

### Non exposé directement au niveau hôte dans la stack prod

- API en port interne `3000`
- front en port interne `80`
- Dozzle sans `ports` hôte
- services de données non publiés en frontal web par défaut

## Dépendances externes sensibles

### Google OAuth / Google APIs

Points d'entrée :

- `GET /auth/google/callback`
- `GET /contacts/google/callback`
- flux Google Mail / Contacts / Drive / Calendar

Risques :

- détournement de callback ;
- token de refresh compromis ;
- scope excessif ;
- fuite d'information dans erreurs/logs.

### SMTP / Mailu

Points d'entrée :

- `mail.${DOMAIN_BASE}` pour webmail
- envoi de messages via `public/contact`

Risques :

- exposition d'interface mail ;
- abus formulaire contact ;
- fuite de configuration SMTP ;
- réputation domaine / abuse.

### Vaultwarden

Points d'entrée :

- `vault.${DOMAIN_BASE}` si profil activé
- bridge applicatif `vaultwarden-bridge.service.ts`

Risques :

- brute-force ou attaques auth ;
- mauvaise protection de l'admin token ;
- fuite via bridge ou logs ;
- couplage excessif entre app et coffre.

## Chemins d'escalade plausibles

### Chemin 1 — public vers compte utilisateur

1. attaque sur `login`, `forgot`, callback OAuth ou partage public
2. compromission session ou compte
3. accès aux zones `files`, `storage`, `vault`, `mail`, `settings`

### Chemin 2 — utilisateur vers admin

1. compromission compte utilisateur
2. recherche de faiblesse d'autorisation sur routes sensibles
3. tentative de pivot vers `/admin/*` ou helpers admin CV

### Chemin 3 — exposition module optionnel

1. activation involontaire ou non maîtrisée d'un profil `vault` / `ops`
2. publication web du service
3. exploitation d'une interface additionnelle

### Chemin 4 — secret vers persistance

1. fuite de secret runtime ou token
2. accès à API, intégration externe ou composant d'admin
3. maintien d'accès via refresh token, OAuth ou service tiers

## Faux services morts / endpoints oubliés

Points à surveiller :

- routes helper `cv`
- callbacks OAuth peu utilisés
- profils Compose non activés en routine mais disponibles
- services de monitoring/ops activables
- éventuels sous-domaines résiduels non revus après changement de profils

Interprétation :

- ce ne sont pas forcément des failles ;
- ce sont des zones où l'oubli opérationnel est plausible ;
- elles doivent être revues lors de toute mise en prod.

## Priorités issues de cette revue

### P1

- auth publique et callbacks OAuth
- routes admin et helpers admin
- partages publics
- exposition de Vaultwarden si activé
- rotation finale des secrets historiquement exposés

### P2

- formulaire `public/contact`
- surfaces upload/import
- modules ops et interfaces annexes
- cohérence DNS / sous-domaines réellement utilisés

### P3

- endpoints publics de contenu statique ou CV
- reconnaissance opportuniste sur domaines secondaires

## Décision de suite

Suite recommandée après cette revue :

1. produire une checklist de durcissement consolidée ;
2. définir la stratégie de détection minimale ;
3. cadrer le premier honeypot avant toute implémentation.
