# Honeypot Strategy

Date: 2026-07-12
Scope: `GG-Project` root + `personal-cloud-infra`

## Objectif

Déployer un leurre basse interaction qui améliore la détection sans exposer l'application réelle.

## Choix retenu

Premier honeypot retenu :

- `HTTP admin panel factice`

Non retenu pour la v1 :

- `SSH` : plus sensible à exposer proprement et plus facile à mal isoler
- faux endpoint branché sur l'API réelle : refusé car trop proche du coeur applicatif

## Objectifs de détection

Le honeypot doit capter :

- scans opportunistes ;
- accès à des chemins admin classiques ;
- tentatives de soumission de formulaires ;
- bots génériques cherchant une console ;
- premières phases de brute-force web.

## Ce qui est interdit

Le honeypot ne doit jamais :

- partager le réseau `internal`, `vault` ou `mail` ;
- accéder à Mongo, Redis, API, Vaultwarden ou Docker socket ;
- partager un volume applicatif réel ;
- utiliser un secret de production ;
- authentifier réellement un utilisateur ;
- renvoyer une route ou un backend applicatif réel.

## Architecture retenue

Service :

- `admin-console`

Implémentation :

- script Python stdlib `personal-cloud-infra/admin-console/admin_console.py`
- panneau admin factice basse interaction
- aucun backend réel
- noms techniques volontairement neutres pour ne pas signaler le rôle du service

Isolement réseau :

- réseau dédié `gg-project_admin_console`
- prod : seul Traefik rejoint aussi ce réseau pour router le leurre
- local : exposition directe sur port dédié, sans réseau applicatif partagé

Volumes :

- volume dédié `gg-project_admin_console_logs`
- seul artefact persistant : `admin-console.jsonl`

Profils Compose :

- profil explicite `admin-console`
- activation manuelle uniquement

## Points d'exposition

### Local

- `http://127.0.0.1:${ADMIN_CONSOLE_HOST_PORT:-8999}`

### Production

- `https://admin-console.${DOMAIN_BASE}`

## Journalisation

Fichier JSONL :

- `/logs/admin-console.jsonl` dans le volume `admin_console_logs`

Format minimal par événement :

- `timestamp`
- `source_ip`
- `target`
- `type`
- `method`
- `path`
- `status`
- `user_agent`
- `referer`
- `content_length`
- `field_names`

Important :

- les valeurs de formulaire ne sont pas conservées ;
- seuls les noms de champs sont conservés pour éviter de stocker des secrets saisis.

## Revue et collecte

Commandes :

```bash
make admin-console-up
make admin-console-down
make admin-console-logs
make admin-console-up-prod
make admin-console-down-prod
make admin-console-logs-prod
make admin-console-review
make admin-console-review-cron
```

Collecte :

- `make admin-console-review` lit le volume de logs et génère un rapport sous `docs/security/admin-console-review-<UTC>.log`
- `make admin-console-review-cron` installe une collecte périodique

Cadence recommandée :

- toutes les `15 min` si le profil est exposé
- revue humaine quotidienne si des hits existent

## Déclencheurs d'investigation

Ouvrir une investigation si au moins un point est vrai :

1. un `POST` arrive sur `/admin/login`, `/login` ou `/wp-admin`
2. une même IP déclenche `>= 5` hits dans la fenêtre de revue
3. une IP touche plusieurs chemins admin distincts
4. des hits apparaissent peu après une alerte réseau, auth ou fail2ban
5. le honeypot est sollicité alors qu'il n'est pas censé être référencé publiquement

## Validation du lot

### H1 - Cadrage

- type utile défini : `HTTP admin panel factice`
- objectifs de détection définis
- interdictions explicites définies

### H2 - Isolation

- profil Compose `admin-console` présent
- réseau dédié `admin-console` présent
- volume dédié `admin_console_logs` présent
- aucune jointure au réseau applicatif coeur

### H3 - Journalisation

- logs dédiés en JSONL
- revue périodique disponible via `make admin-console-review`
- collecte cron disponible

### H4 - Exploitation

- activation / désactivation documentées
- arrêt du honeypot indépendant des services coeur
- aucun secret, volume de prod ou service critique partagé
