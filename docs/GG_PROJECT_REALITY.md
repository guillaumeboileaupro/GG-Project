# État réel et méthode GG-Project

> Le processus d'exécution des six phases, les portes de validation et les règles de réconciliation Git sont détaillés dans [`DEVELOPMENT_EXECUTION_PLAN.md`](DEVELOPMENT_EXECUTION_PLAN.md). La PR #19 doit rester l'unique PR ouverte jusqu'à décision de fusion.

Audit documentaire et statique du 2026-11-08. Aucun service démarré, aucune donnée réelle modifiée et aucun déploiement.

## Architecture constatée

| Dépôt | Responsabilité observée | Preuves locales |
|---|---|---|
| GG-Project | Make/scripts, CI transversale, documentation; contient aussi GG-AI optionnel | `Makefile`, `.github/workflows`, `GG-AI/`, `.gitmodules` |
| GG-Front | Angular 19 standalone, PWA, navigation et clients API | `package.json`, routes et service worker |
| GG-API | NestJS 11, JWT global, ACL, métier, fichiers/stockage, worker BullMQ | `app.module.ts`, contrôleurs/services, `package.json` |
| GG-Shared | contrats TypeScript compilés consommés localement par Front/API | `src/`, `tsconfig.build.json`, dépendances `file:../GG-Shared` |
| GG-Infra | Compose/Traefik, MongoDB 7, Redis 7, volumes, réseaux et profils | fichiers `docker-compose*.yml`, `traefik/` |

Le modèle demandé est donc déjà en place. Aucun déplacement d'architecture n'est justifié.

## Fonctionnalités dont l'existence est prouvée par le code

- Authentification JWT/refresh/MFA, garde global et routes publiques explicites.
- ACL, comptes utilisateurs, paramètres et événements de sécurité.
- Fichiers et stockage par chemins relatifs, disques configurés et uploads/downloads.
- Drive, albums/photos et développement RAW; notes versionnées; calendrier; contacts; mail et intégrations Google.
- Coffre/Vaultwarden, CV, administration/monitoring et service photo IA optionnel.
- Front PWA avec tests unitaires et Playwright; API Jest; Shared avec tests Node.

Ce constat signifie `IMPLEMENTED`, pas une validation exhaustive en exécution. Les affirmations historiques de couverture dans `TODO.md` n'ont pas été reconverties en défauts ni en preuves sur le SHA courant.

## Services, dépendances et CI

- Runtime principal : Node 20 en CI; Angular 19, NestJS 11, TypeScript; MongoDB/Mongoose; Redis/BullMQ; Traefik 3.
- CI racine `Monorepo CI` : hygiène des types, launcher, build/lint/test Shared, API et Front, avec artefacts de diagnostic.
- `CV Agent API CI` : build/tests ciblés, validation des graphes Compose local/prod et image API.
- La CI dépend d'un `SUBMODULES_PAT` en lecture sur les quatre dépôts privés.
  *Mise à jour 2026-12-24 : obsolète. Les cinq dépôts sont publics ; depuis la PR #22, la CI récupère les sous-modules sans jeton personnel, et le secret `SUBMODULES_PAT` a été supprimé.*
- Dernière preuve distante observée pour la branche de mission : deux workflows verts au SHA `d9073103622dd653bb542eecee8672221ccc5a65`. Les changements ajoutés après ce SHA exigent une nouvelle CI.

## Instructions et skills

L'ancien `AGENT.md` et neuf skills projet ont été conservés. Ils contiennent des contraintes utiles (Docker système, non-destruction des volumes, secrets, tests ciblés). `AGENTS.md` devient l'entrée Codex concise et pointe vers eux sans duplication.

Skills globaux retenus : méthode/preuves, économie de tokens, worktrees/PR, commits, CI GitHub, contrats API, TypeScript sans `any`, architecture SOLID, migrations, Compose, dépendances, sécurité/confidentialité, documentation et reporting. Les skills Android, Cast, UI spécialisés ou scientifiques restent hors périmètre tant qu'aucun besoin ne les déclenche.

Un seul skill local a été ajouté : `gg-project-coordination`, pour les invariants spécifiques aux sous-modules et aux pointeurs Git.

## Travaux réellement restants

Les durées sont volontairement laissées au coordinateur.

| Priorité | Travail restant | Responsable | Temps restant (min / max / méd.) |
|---|---|---|---|
| P1 | Choisir le premier besoin ArtCraft et le format pilote; autoriser ou refuser le spike synthétique | Propriétaire | Non estimé — coordinateur |
| P1 | Revalider la CI après les compléments documentaires de cette branche | Codex, après push | Non estimé — coordinateur |
| P2 | Si le pilote est autorisé : vérifier un seul outil/version (licence, réseau, CSP, import/export synthétique, auto-hébergement) | Codex | Non estimé — coordinateur |
| P2 | Décider ensuite entre lien externe, téléchargement natif ou pilote WASM; aucun flux fichiers avant cette décision | Propriétaire | Non estimé — coordinateur |

Les anciennes listes de couverture, audits et idées ne sont pas reprises ici : aucune preuve n'établit qu'elles soient des défauts actuels bloquants.

## Décisions nécessaires

1. Ouvrir ou non l'unique PR de cette branche après CI.
2. Choisir `PdfCraft`, `WordCraft` ou aucun pilote.
3. Autoriser séparément le téléchargement/exécution d'un build ArtCraft synthétique lors d'une mission future.

Prochaine action recommandée : terminer la validation documentaire et la CI de cette branche, puis attendre le choix du propriétaire. Aucun développement ArtCraft avant cela.
