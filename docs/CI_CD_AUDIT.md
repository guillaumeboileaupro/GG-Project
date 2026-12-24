# Audit CI/CD — GG-Project

État au 2026-12-24. Ce document décrit la CI réelle du dépôt racine et la stratégie de conservation des artefacts.
Il est mis à jour de façon additive : les décisions précédentes restent visibles dans l'historique des PR citées.

## Workflows

| Workflow | Fichier | Jobs | Contrôles bloquants |
|---|---|---|---|
| Monorepo CI | `.github/workflows/ci.yml` | `shared`, puis `api` et `front` | Audit de typage (`make type-audit-ci`), seuil de couverture du lanceur local, build, lint et tests de GG-Shared ; build, lint et tests avec couverture de GG-API ; build, lint et tests avec seuil de couverture CV Agent de GG-Front |
| CV Agent API CI | `.github/workflows/cv-agent-api.yml` | `cv-agent-api` | Build de GG-Shared et GG-API, tests avec seuil ≥ 95 % sur le module CV Agent, validation des graphes Compose local et production, build de l'image Docker de l'API |

Les dépôts GG-API, GG-Front, GG-Infra et GG-Shared n'ont pas de workflow sur leur branche principale. Ils sont validés à travers les sous-modules épinglés par le dépôt racine.

## Dépôts publics : accès et permissions

- Sous-modules publics récupérés par `actions/checkout` (`submodules: true`) sans jeton personnel. `SUBMODULES_PAT` n'est plus utilisé (#22).
- `permissions: contents: read` sur les deux workflows ; permissions par défaut du dépôt : `read`.
- `persist-credentials: false` : le jeton de checkout n'est pas conservé dans `.git/config` du runner.
- Actions épinglées sur des SHA complets, vérifiés contre les tags officiels :

| Action | SHA | Tag |
|---|---|---|
| `actions/checkout` | `11d5960a326750d5838078e36cf38b85af677262` | v4.4.0 |
| `actions/setup-node` | `49933ea5288caeca8642d1e84afbd3f7d6820020` | v4.4.0 |
| `actions/upload-artifact` | `ea165f8d65b6e75b540449e92b4886f43607fa02` | v4.6.2 |

- Aucun secret n'est nécessaire aux tests standards. Une PR venant d'un fork exécute la même CI.

## Incident : quota de stockage d'artefacts

Symptôme (runs `main` 51346031362 et 51346031367, 2026-12-23) : `Failed to CreateArtifact: Artifact storage quota has been hit`.
Seules les étapes d'upload échouaient (« Upload API diagnostics », « Upload API coverage », « Upload frontend build diagnostics », « Upload diagnostics ») ; compilation, lint et tests passaient.

Cause : chaque exécution envoyait six artefacts (logs et répertoires de couverture), y compris pour les exécutions vertes, avec la rétention par défaut du dépôt (90 jours). Chaque commit de PR lançait en plus chaque workflow deux fois (`push` et `pull_request`).

## Stratégie de conservation

| Donnée | Avant | Maintenant | PR |
|---|---|---|---|
| Couverture (instructions, branches, fonctions, lignes) | Artefact `coverage/` à chaque exécution | Tableau dans le *Step Summary* du job, à chaque exécution | #22 |
| Logs de test complets | Artefact à chaque exécution, 90 jours | Logs du job ; artefact **uniquement en cas d'échec**, 3 jours, nom unique par exécution et relance | #22, ce document |
| Logs de build | Artefact à chaque exécution | Logs du job | #22 |
| Exécutions par commit de PR | 2 par workflow | 1 par workflow ; une exécution dépassée est annulée, sauf sur `main` | #25 |

Règles :

- Un upload de diagnostic est **informatif** : `if: failure()` et `continue-on-error: true`. Il ne masque jamais l'échec du job, qui reste rouge par l'étape fautive.
- Aucune étape de compilation, lint, test ou sécurité ne porte `continue-on-error`.
- Aucun artefact existant n'a été supprimé. Les artefacts de sauvegarde ou de release ne sont pas concernés : la CI n'en produit pas.

## État mesuré

- Après #22, `main` est vert sur les deux workflows (exécutions `push` du 2026-12-24).
- #25 : une seule exécution par workflow sur la PR (contre 4 auparavant), toutes deux vertes.
- OOM Jest intermittent (exit 134, run 51422318857) : corrigé par GG-API#6 (`workerIdleMemoryLimit`, `--maxWorkers=2`) et, pour le job `api`, par #25.
- Stock restant au 2026-12-24 : 102 artefacts (27,8 Mo), tous issus de la branche de la PR #19, qui utilise encore l'ancien workflow. Ils expirent le 2027-02-06. Caches : 29 entrées, 1,9 Go (quota séparé de 10 Go par dépôt).

## Actions du propriétaire

- Réduire la rétention par défaut du dépôt (Settings → Actions → General → *Artifact and log retention*), actuellement 90 jours.
- Supprimer le secret de dépôt `SUBMODULES_PAT`, devenu inutile.
- Désactiver *Allow GitHub Actions to create and approve pull requests* (actuellement activé sur GG-Project).
- Reconstruire la PR #19 sur `main` (T07) pour qu'elle cesse de produire des artefacts avec l'ancien workflow.

## Compatibilité avec un clone public (T05, 2026-12-24)

| Contrôle | Résultat |
|---|---|
| `secrets.*` dans les workflows | Aucune référence ; aucun `pull_request_target` ni `workflow_run` |
| Clone HTTPS récursif sans identifiant | OK (4 sous-modules et sous-module imbriqué de GG-Front) |
| Dépendances npm | Registre public `registry.npmjs.org` uniquement dans les 3 lockfiles ; aucun `.npmrc` ; GG-Shared consommé par `file:../GG-Shared` |
| Sous-module imbriqué `GG-Front/stubs/personal-cloud-shared` | Pointe vers l'ancien nom de GG-Shared, servi par la redirection GitHub. Fonctionne, mais dépend de cette redirection : retiré par GG-Front#6 |
| Dockerfiles (`GG-API`, `GG-AI`) | Images de base publiques (`node:20-slim`, `python:3.11-slim`) ; aucun jeton, aucun `git clone` |
| Images Compose | Toutes publiques (Docker Hub, `ghcr.io`) ; `amir20/dozzle:latest` n'est pas épinglée (reproductibilité, hors CI) |
| Permissions du `GITHUB_TOKEN` | `read` par défaut sur les 5 dépôts ; approbation de PR par Actions désactivée sur GG-Project le 2026-12-24 |
| PR venant d'un fork | Même CI, sans secret ; l'approbation des premiers contributeurs reste celle de GitHub par défaut |

La CI de #22, #25 et #27 tourne avec le seul `GITHUB_TOKEN` en lecture : cela prouve qu'aucun identifiant personnel n'est nécessaire.
