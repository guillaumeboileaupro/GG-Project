# Skill Docker

Utiliser ce skill pour toute tâche liée à Docker, Docker Compose, au démarrage local, aux réseaux, volumes ou scripts infra.

## Règles hôte

- Utiliser Docker système via `docker.service`.
- Docker Snap est interdit pour ce projet.
- Ne pas redémarrer ni dépendre de `snap.docker.dockerd`.
- Avant de conclure à un bug applicatif, vérifier qu'un seul daemon Docker est actif.

## Démarrage local

- Préserver `make up`, `make up-front` et les scripts de `scripts/docker/`.
- Ne pas imposer de build lourd si le besoin utilisateur est local et simple.
- Ne pas rendre `photo-ai` ou un autre service optionnel bloquant sans raison.
- Garder les ports exposés au strict nécessaire.

## Volumes et données

- Ne jamais supprimer, vider ou recréer un volume de base de données comme étape normale de debug.
- Diagnostiquer en lecture seule d'abord.
- Proposer sauvegarde/restauration non destructive avant toute action risquée.
- Les tests et démos utilisent uniquement le projet dédié `gg-project-demo` (volumes créés par `GG-Infra/scripts/demo-resources.sh`) et des données synthétiques; ne jamais réutiliser les volumes `gg-project_*` du propriétaire.

## Build

- Plafonner la mémoire de tout build lourd (Angular ≈ 3 Go) : builder buildx `docker-container` avec `--driver-opt memory=…`, ou `systemd-run --user --scope -p MemoryMax=…` hors Docker. Un build non plafonné a déjà fait redémarrer l'hôte.
- Traefik doit rester ≥ v3.8 avec Docker Engine 29; option TLS référencée `default`, pas `default@file`.

## Validation

Selon le changement:

- `docker ps`
- `make doctor`
- syntaxe des scripts touchés avec `bash -n`
- démarrage du service ciblé uniquement si nécessaire
- intégration : `bash scripts/testing/compose-smoke/run.sh` (isolé, nettoie ses propres ressources)
