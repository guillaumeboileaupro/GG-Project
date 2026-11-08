# GG-Project - Instructions pour les agents

Ce depot coordonne l'application de cloud personnel et ses sous-depots `GG-API`, `GG-Front`, `GG-Shared` et `GG-Infra`. Les sous-depots restent les sources de verite de leur code et de leurs tests.

## Priorite absolue : suivre les preuves

Appliquer le skill global `evidence-driven-development` (depuis `~/Documents/Tools/my-skills/skills/evidence-driven-development/SKILL.md` si disponible), puis `token-efficiency`. Les skills ne doivent pas etre copies et diverger entre depots.

- Une seule mission active et un seul agent actif dans l'ensemble GG-Project. Une seule PR/MR ouverte par workflow coordonne, sauf autorisation explicite du proprietaire.
- Claude : investigations et validations d'environnement lorsque missionne. Codex : corrections et developpement lorsque missionne. Une affectation differente doit etre explicite. Aucun prompt ne doit nommer deux agents responsables.
- Aucun travail non demande ou speculatif. Examiner le comportement et les preuves avant de modifier le code. Ne pas repeter des tests couvrant deja le meme SHA et la meme configuration.
- Le proprietaire autorise les operations sur les appareils, deploiements, changements d'infrastructure, environnements prives, secrets, donnees et toute fusion.
- Un probleme non confirme reste une hypothese. Les statuts CI PASS, INSTALLED, HARDWARE PASS, PARTIAL, FAIL et NOT RUN ne sont jamais interchangeables.
- Tests cibles d'abord ; CI, revues, audits et controles de securite obligatoires ensuite. Ne jamais contourner un garde-fou.
- Une correction minimale par PR/MR. Pas de refactoring annexe, pas de changement d'architecture sans preuve et accord.
- A la fin, fournir resultat, chemin des fichiers, SHA, tests, preuve reelle, limites, PR/MR et prochaine action. Nettoyer seulement les artefacts temporaires crees dans la mission.
- Dans chaque bilan, un seul tableau global du temps restant avec les colonnes `Priorite | Travail restant | Responsable | Temps restant (min / max / med.)` ; valeurs en heures. Le coordinateur estime, les agents apportent des faits. Retirer les travaux termines ou abandonnes ; ne pas doubler les estimations. Ne pas inventer d'heures pour de simples possibilites.

## Architecture a conserver

- `GG-Front` : interface Angular, navigation, UX, authentification du client et appels a l'API.
- `GG-API` : NestJS, authentification/autorisations, regles metier, fichiers et stockage. Aucun contournement de la couche API par une nouvelle integration.
- `GG-Shared` : contrats et types partages. Faire evoluer les contrats seulement si necessaire.
- `GG-Infra` : Docker Compose, reverse proxy, isolation reseau, stockage persistant et secrets.
- `GG-Project` : orchestration, documentation, commandes Make et cadre transversal. Eviter d'y dupliquer le code des sous-depots.

Les flux de fichiers restent scopes a l'utilisateur, soumis a l'ACL et aux protections de chemin existantes. Ne jamais exposer un volume Docker, un jeton, un secret ou un repertoire utilisateur a un editeur tiers sans validation explicite. Ne pas modifier les volumes persistants ni demarrer un service en production sans autorisation.

## Skills pertinents selon le travail

Charger seulement les skills necessaires, en plus des deux fondamentaux :
- `git-worktree-pr-workflow`, `conventional-commits-pr`, `agent-handoff-review` : Git et passation.
- `api-contract-testing`, `typescript-no-any`, `solid-code-design` : API, Angular, types et contrats.
- `docker-compose-operations`, `dependency-update-review`, `github-ci-diagnosis` : infrastructure et CI.
- `privacy-first-local-ai`, `hardware-safety` : traitements locaux, secrets, appareils et donnees.
- `responsive-accessibility-review`, `ui-component-design` : interface et experience utilisateur.
- `development-reporting`, `dashboard-maintenance` : bilans, seulement si applicable.

Les skills sont installes globalement avec `bash ~/Documents/Tools/my-skills/scripts/install.sh` ; si un skill manque, le signaler sans inventer de fichier local. La simple existence d'un skill ne constitue pas une mission.

## ArtCraft - integration demandee

L'objectif est de rendre des outils ArtCraft accessibles dans GG-Project sans perdre l'authentification, la confidentialite ni le controle des fichiers. Suivre `docs/ARTCRAFT_INTEGRATION.md`.

Avant toute implementation, verifier pour chaque application ArtCraft sa licence, la version, les capacites web ou locales, l'API d'import/export reelle, la politique CSP/iframe et la compatibilite avec l'architecture GG. Ne pas promettre une integration native a partir d'un simple lien.

Une premiere tranche possible est un catalogue de lanceurs opt-in sans partage automatique de fichiers. L'edition directe des fichiers GG-Project n'est pas autorisee tant que l'interface technique et les controles de consentement n'ont pas ete valides.
