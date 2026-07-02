# AGENT.md

## Objectif

Ce document fixe la manière correcte de travailler sur `GG-Project`.
Il sert de cadre pour un agent de code ou pour un contributeur humain afin de limiter les régressions, éviter les écarts de sécurité et garder un workflow cohérent.

## Priorités

Toujours respecter cet ordre:

1. Ne pas casser l'existant.
2. Préserver la sécurité du projet et des secrets.
3. Produire un changement minimal, lisible et vérifiable.
4. Documenter les hypothèses et les limites.

## Périmètre du dépôt

Le workspace racine orchestre plusieurs projets liés:

- `personal-cloud-infra`: Docker Compose, reverse proxy, variables d'environnement, sécurité d'infra.
- `personal-cloud-api`: backend principal.
- `personal-cloud-front`: frontend principal.
- `personal-cloud-ai`: services IA annexes.
- `personal-cloud-shared`: code partagé.
- `scripts`: automatisation locale, sécurité, démarrage, maintenance.

Le dépôt racine agit comme point d'entrée opérationnel. Les commandes doivent être lancées depuis la racine sauf mention contraire.

## Règles de travail

- Lire le contexte existant avant d'éditer.
- Préférer les changements ciblés aux refontes larges.
- Ne jamais modifier ou exposer des secrets réels.
- Ne jamais commiter `.env.local`, `.env.prod`, `.env` ou des tokens.
- Ne pas supposer qu'un service optionnel est requis au démarrage si le besoin utilisateur est plus simple.
- Si un flux local est lent, privilégier le démarrage des seuls services nécessaires.
- Toute modification du démarrage local doit rester compatible avec `make up`, `make up-front` et les scripts de `scripts/docker/`.

## Standards de code

- Respecter PEP 8 pour tout code Python.
- Respecter les principes SOLID quand ils s'appliquent à la structure du code.
- Appliquer une logique de software craftsmanship: code lisible, simple, cohérent, refactoré proprement et sans dette inutile ajoutée.
- Préférer des fonctions et classes courtes, avec une responsabilité claire.
- Éviter les duplications quand une factorisation simple améliore réellement la maintenance.
- Nommer le code de façon explicite, stable et compréhensible sans commentaire inutile.

## Tests et documentation

- Toute modification fonctionnelle doit s'accompagner de tests adaptés ou d'une justification explicite si ce n'est pas faisable.
- Un bug corrigé doit, si possible, être couvert par un test de non-régression.
- Une modification de script, d'infra ou de bootstrap local doit être validée par un test d'exécution, un check de syntaxe, ou une vérification opérationnelle équivalente.
- Le code ajouté ou modifié doit être documenté au niveau utile:
  - commentaires courts seulement là où le code n'est pas immédiatement évident
  - mise à jour de la documentation de workflow si une commande, une règle ou un comportement change
  - mise à jour des variables d'environnement documentées si leur sens ou leur usage change
- Ne pas ajouter de commentaire décoratif ou redondant.

## Skills agents

Les règles globales restent dans ce fichier. Les règles spécialisées sont rangées dans `.agents/skills/`.

Avant une tâche, un agent doit lire `AGENT.md`, puis charger uniquement les skills pertinents:

- `.agents/skills/architecture/SKILL.md` pour l'organisation du monorepo et les frontières entre services
- `.agents/skills/security/SKILL.md` pour les secrets, variables d'environnement, ports, permissions et durcissement
- `.agents/skills/git/SKILL.md` pour branches, commits, historique, tags et discipline Git
- `.agents/skills/python/SKILL.md` pour Python, scripts, backend, dépendances et `uv`
- `.agents/skills/docker/SKILL.md` pour Docker, Compose, daemon, volumes, réseaux et démarrage local
- `.agents/skills/testing/SKILL.md` pour tests, validation minimale et non-régression
- `.agents/skills/documentation/SKILL.md` pour README, commentaires utiles et documentation de workflow
- `.agents/skills/code-review/SKILL.md` pour revue avant livraison
- `.agents/skills/release/SKILL.md` pour préparation de livraison ou déploiement

Un skill ne remplace jamais les priorités de ce fichier. En cas de conflit, appliquer la règle la plus sûre et la plus restrictive.

## Workflow recommandé

Avant toute modification:

1. Vérifier l'état Git.
2. Lire les fichiers concernés.
3. Identifier les dépendances runtime touchées.
4. Définir le plus petit changement possible.

Après toute modification:

1. Vérifier la syntaxe des scripts modifiés.
2. Vérifier le comportement minimal attendu.
3. Résumer clairement ce qui a changé et ce qui n'a pas été validé.

## Règles de commit

Les messages de commit doivent suivre la spécification Conventional Commits:

- référence: `https://www.conventionalcommits.org/en/v1.0.0/`
- format attendu: `<type>(<scope optionnel>): <description>`

Types recommandés pour ce projet:

- `feat`: ajout de fonctionnalité
- `fix`: correction de bug
- `docs`: documentation
- `refactor`: refactor sans changement fonctionnel voulu
- `perf`: amélioration de performance
- `test`: ajout ou correction de tests
- `build`: changement de build, Docker, dépendances
- `ci`: changement de CI/CD
- `chore`: maintenance diverse

Règles associées:

- la description doit être courte, concrète et à l'impératif
- éviter les messages vagues comme `update`, `fix stuff`, `wip`
- utiliser un `scope` quand il apporte de la clarté, par exemple:
  - `fix(api): harden local bootstrap`
  - `build(infra): recreate stale docker networks on local start`
  - `docs(agent): add commit and validation rules`
- utiliser `!` seulement pour un breaking change réel
- si un breaking change existe, le documenter aussi dans le corps du commit

## Commandes de référence

Démarrage local:

- `make up`
- `make up-front`
- `make open-local-app`

Arrêt:

- `make down`
- `make down-front`

Diagnostic:

- `make doctor`
- `make security-audit`
- `make env-audit`
- `make print-api-env`

Logs:

- `make logs`
- `make logs s=api`
- `make logs s=front`

## Politique sécurité

- Les valeurs locales peuvent rester en HTTP uniquement pour le développement.
- En production, `FORCE_HTTPS=true` est attendu.
- Les secrets JWT, session et refresh doivent être robustes.
- Les surfaces exposées doivent rester limitées aux ports et services nécessaires.
- Une modification qui augmente l'exposition réseau ou contourne une protection doit être explicitement justifiée.
- Ne pas introduire de dépendance directe inutile à `docker.sock`.
- Ne pas rendre `photo-ai` bloquant pour un usage local qui n'en a pas besoin.

## Politique de modification

Pour les scripts:

- Garder des scripts shell robustes: `set -euo pipefail`.
- Favoriser les variables d'environnement explicites.
- Préférer les messages d'erreur actionnables.

Pour Docker / infra:

- N'utiliser qu'une seule installation Docker sur la machine.
- Docker Snap est interdit pour ce projet et ne doit pas être réinstallé ni redémarré.
- Le daemon attendu est le Docker standard système via `docker.service`.
- Aucun script du projet ne doit redémarrer ou dépendre de `snap.docker.dockerd`.
- Avant de conclure à un bug applicatif Docker, vérifier qu'il n'existe pas de second daemon actif.
- Éviter d'imposer des builds lourds si le scénario utilisateur ne les nécessite pas.
- Préserver la compatibilité locale avant d'étendre la logique.
- Ne pas introduire de dépendance runtime forte à un service optionnel sans raison.

Pour frontend / backend:

- Ne pas modifier le comportement utilisateur au-delà de la demande.
- Garder le routage local cohérent avec `localhost` et les URLs documentées.
- Préférer une architecture claire à un correctif rapide opaque.
- Si une partie du code devient difficile à tester ou à comprendre, réduire la complexité avant d'ajouter de nouvelles couches.

## Validation minimale attendue

Selon la zone modifiée, vérifier au minimum:

- script shell: `bash -n <script>`
- Python: lint/style cohérent avec PEP 8 et exécution minimale si concerné
- infra locale: `make doctor` ou `docker ps`
- Docker hôte: vérifier qu'un seul daemon est actif et que `docker.service` est la source utilisée
- démarrage local: vérifier que le service visé répond
- sécurité: `make security-audit` si la stack est lancée
- logique métier: exécuter les tests disponibles pertinents pour la zone modifiée
- correctif de bug: ajouter ou exécuter un test de non-régression si possible

Si une validation complète n'est pas possible, l'indiquer explicitement.

## Interdictions

- Ne jamais considérer la suppression d'une base de données comme une étape normale de debug ou de réparation.
- Ne pas supprimer des données utilisateur ou de développement pour "réparer" un souci local.
- Ne pas recréer, vider, réinitialiser ou remplacer un volume de base de données sans sauvegarde préalable ou validation explicite de l'utilisateur.
- Ne pas lancer de commande destructive sans nécessité claire.
- Ne pas réécrire massivement des fichiers sans bénéfice net.
- Ne pas masquer un problème de sécurité par un contournement silencieux.
- Ne pas laisser un agent modifier le comportement de production sans validation explicite.

En cas d'incident sur une base locale, l'ordre de priorité est:

- diagnostiquer en lecture seule
- récupérer les logs et l'état runtime
- tenter une sauvegarde ou une copie du volume
- proposer une restauration non destructive
- n'envisager une réinitialisation qu'en dernier recours, après accord explicite

## Format attendu des comptes rendus

Le compte rendu doit toujours préciser:

- ce qui a été changé
- pourquoi
- ce qui a été vérifié
- ce qui reste à vérifier
- les risques ou hypothèses

## Cas spécifique de ce projet

Pour `GG-Project`, un agent doit privilégier:

- un démarrage local rapide pour les usages courants
- l'isolation des services optionnels
- la sécurité des variables d'environnement
- des changements réversibles et faciles à auditer

Si un besoin concerne seulement l'ouverture locale de l'application, l'agent doit éviter de déclencher des builds lourds inutiles.
