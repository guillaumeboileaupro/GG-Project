# Notes de migration `personal-cloud-*` vers `GG-*`

## Noms appliqués

- `personal-cloud-api` -> `GG-API`
- `personal-cloud-front` -> `GG-Front`
- `personal-cloud-infra` -> `GG-Infra`
- `personal-cloud-shared` -> `GG-Shared`
- `personal-cloud-ai` -> `GG-AI`

Les packages npm utilisent des noms minuscules valides :

- `GG-API` publie le package local `gg-api`
- `GG-Front` publie le package local `gg-front`
- `GG-Shared` publie le package local `gg-shared`

## Références conservées

Certaines références `personal-cloud` peuvent encore apparaître localement hors fichiers versionnés :

- fichiers `.env`, `.env.local`, `.env.prod` : non modifiés volontairement, car ils peuvent contenir des secrets ou pointer vers une base existante ;
- manifests de backup historiques : conservés comme traces d'archives existantes ;
- fichiers `.git` et `.git/modules` locaux : stockage interne Git des sous-modules déplacés, sans impact sur un clone neuf ;
- caches générés : non versionnés et supprimables.

Les fichiers versionnés actifs utilisent les noms `GG-*`, `gg-shared`, `gg_project` et `/tmp/gg-project-uploads`.
