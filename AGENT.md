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

- `GG-Infra`: Docker Compose, reverse proxy, variables d'environnement, sécurité d'infra.
- `GG-API`: backend principal.
- `GG-Front`: frontend principal.
- `GG-AI`: services IA annexes.
- `GG-Shared`: code partagé.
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

## TODO sécurité et couverture de tests

Le fichier `TODO_SECURITE_GG_PROJECT.md` est la référence pour le backlog sécurité/test du backend `GG-API`.

Un agent doit le consulter avant d'ajouter ou modifier des tests dans `GG-API`, surtout pour les zones suivantes:

- sécurité, authentification, autorisation, guards, strategies et middleware;
- services sensibles comme `vault`, `mail`, `public-contact`, `users` et `admin`;
- accès aux données utilisateur;
- endpoints exposés;
- erreurs, logs, secrets et appels externes.

Règles spécifiques:

- Ne pas chercher uniquement des `TODO` ou `FIXME` dans le code: le backlog réel est aussi dans les fichiers critiques sans spec adjacente.
- Ne pas se contenter d'augmenter le nombre de tests: les tests doivent couvrir les risques sécurité réels.
- Prioriser les tests sur les fichiers sensibles avant les tests purement fonctionnels.
- Pour chaque test ajouté, couvrir au moins un comportement vérifiable: autorisation, entrée invalide, erreur externe, accès interdit, cas limite ou non-régression.
- Ne pas ajouter de test fragile qui dépend d'un ordre d'exécution, du réseau externe réel ou d'un secret local.
- Ne pas désactiver un test existant pour faire passer la suite sans justification explicite.
- Ne pas introduire `it.skip`, `test.skip`, `describe.skip` ou `test.todo` comme solution de contournement.

Ordre de priorité recommandé pour `GG-API`:

1. `src/common/security.middleware.ts`
2. guards et strategies d'authentification non couverts
3. `src/users/users.service.ts`
4. `src/admin/admin.controller.ts`
5. un service sensible parmi:
   - `src/vault/vault.service.ts`
   - `src/vault/vaultwarden-bridge.service.ts`
   - `src/mail/google.service.ts`
   - `src/public-contact/public-contact.service.ts`

Quand un agent travaille sur cette dette de tests, il doit:

1. lire `TODO_SECURITE_GG_PROJECT.md`;
2. choisir le fichier prioritaire le plus critique;
3. lire le fichier source et ses dépendances directes;
4. créer un `*.spec.ts` adjacent si absent;
5. tester les cas sécurité et erreurs avant les cas uniquement nominaux;
6. lancer la suite ciblée puis, si raisonnable, la suite complète.

Commandes de validation recommandées pour `GG-API`:

```bash
cd GG-API
npm test -- --runInBand
```

Si une suite ciblée est préférable:

```bash
cd GG-API
npm test -- <nom-du-fichier>.spec.ts --runInBand
```

Si une validation complète n'est pas possible, le compte rendu doit expliquer précisément pourquoi et lister la commande non exécutée.

## Workflow recommandé

Avant toute modification:

1. Vérifier l'état Git.
2. Lire les fichiers concernés.
3. Identifier les dépendances runtime touchées.
4. Définir le plus petit changement possible.
5. Si le changement touche `GG-API`, vérifier si `TODO_SECURITE_GG_PROJECT.md` impose une priorité ou une règle de test.

Après toute modification:

1. Vérifier la syntaxe des scripts modifiés.
2. Vérifier le comportement minimal attendu.
3. Résumer clairement ce qui a changé et ce qui n'a pas été validé.
4. Si des tests ont été ajoutés, préciser quel risque ils couvrent.

## Règles pour Codex

Quand Codex travaille sur `GG-Project`, il doit appliquer les règles suivantes:

- Commencer par lire `AGENT.md`.
- Lire `TODO_SECURITE_GG_PROJECT.md` si la tâche touche `GG-API`, les tests, la sécurité, l'authentification, les secrets ou les accès utilisateur.
- Ne pas modifier plusieurs domaines sans nécessité claire.
- Ne pas corriger un problème de sécurité par un contournement silencieux.
- Ne pas supprimer ou assouplir une protection existante pour faire passer un test.
- Ne pas créer de faux test qui valide seulement l'implémentation actuelle sans vérifier le comportement attendu.
- Préférer des tests unitaires ciblés avec mocks explicites aux tests lents ou dépendants du réseau réel.
- Documenter les hypothèses quand le comportement attendu n'est pas évident.

Avant d'écrire du code, Codex doit produire un mini-plan contenant:

1. fichiers lus;
2. fichier ciblé;
3. risque sécurité ou régression visé;
4. tests à créer ou modifier;
5. commande de validation prévue.

Après modification, Codex doit produire un compte rendu contenant:

1. fichiers modifiés;
2. comportement couvert;
3. tests ajoutés;
4. commande exécutée;
5. résultat;
6. limites restantes.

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
  - `test(api): cover security middleware`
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

Backend API:

- `cd GG-API && npm test -- --runInBand`
- `cd GG-API && npm test -- <nom-du-fichier>.spec.ts --runInBand`

## Politique sécurité

- Les valeurs locales peuvent rester en HTTP uniquement pour le développement.
- En production, `FORCE_HTTPS=true` est attendu.
- Les secrets JWT, session et refresh doivent être robustes.
- Les surfaces exposées doivent rester limitées aux ports et services nécessaires.
- Une modification qui augmente l'exposition réseau ou contourne une protection doit être explicitement justifiée.
- Ne pas introduire de dépendance directe inutile à `docker.sock`.
- Ne pas rendre `photo-ai` bloquant pour un usage local qui n'en a pas besoin.
- Toute route sensible doit vérifier l'authentification et l'autorisation côté serveur.
- Toute donnée utilisateur doit être considérée comme non fiable jusqu'à validation.
- Aucun secret ne doit apparaître dans les logs, les erreurs, les fixtures de test ou les snapshots.
- Les appels externes doivent être mockés dans les tests unitaires.
- Les erreurs attendues doivent être testées sans exposer de stack trace ou de détail sensible.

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

Pour les tests backend `GG-API`:

- Créer les specs à côté du fichier testé quand c'est cohérent avec l'organisation existante.
- Mock les dépendances externes: Google, Vaultwarden, mail providers, IA, réseau, filesystem si nécessaire.
- Tester les refus d'accès autant que les succès.
- Tester les entrées invalides autant que les entrées valides.
- Tester les erreurs attendues des dépendances sensibles.
- Ne pas dépendre d'une base de données réelle si le test peut rester unitaire.
- Ne pas utiliser de secret réel dans les fixtures.
- Ne pas snapshots de payload contenant des données personnelles.

## Validation minimale attendue

Selon la zone modifiée, vérifier au minimum:

- script shell: `bash -n <script>`
- Python: lint/style cohérent avec PEP 8 et exécution minimale si concerné
- infra locale: `make doctor` ou `docker ps`
- Docker hôte: vérifier qu'un seul daemon est actif et que `docker.service` est la source utilisée
- démarrage local: vérifier que le service visé répond
- sécurité: `make security-audit` si la stack est lancée
- logique métier: exécuter les tests disponibles pertinents pour la zone modifiée
- backend API: `cd GG-API && npm test -- --runInBand`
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
- Ne pas supprimer, affaiblir ou contourner un test sécurité existant pour accélérer une tâche.
- Ne pas ajouter de dépendance de test lourde si un mock simple suffit.
- Ne pas appeler de service externe réel dans une suite de tests unitaires.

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

Pour une tâche liée aux tests sécurité, le compte rendu doit aussi préciser:

- le fichier critique couvert
- le risque sécurité testé
- les mocks utilisés
- les cas non couverts
- la commande exacte exécutée

## Cas spécifique de ce projet

Pour `GG-Project`, un agent doit privilégier:

- un démarrage local rapide pour les usages courants
- l'isolation des services optionnels
- la sécurité des variables d'environnement
- des changements réversibles et faciles à auditer
- la couverture progressive des fichiers sensibles de `GG-API`
- les tests de sécurité utiles plutôt que la couverture artificielle

Si un besoin concerne seulement l'ouverture locale de l'application, l'agent doit éviter de déclencher des builds lourds inutiles.

## Instruction directe pour Codex

```text
Tu travailles sur GG-Project.

Lis d'abord AGENT.md.
Si la tâche touche GG-API, les tests, l'authentification, l'autorisation, les secrets, les logs ou les accès utilisateur, lis aussi TODO_SECURITE_GG_PROJECT.md.

Objectif actuel:
augmenter la couverture de tests sécurité du backend sans casser l'existant.

Priorité:
1. security.middleware.ts
2. guards/strategies auth non testés
3. users.service.ts
4. admin.controller.ts
5. service sensible parmi vault, vaultwarden-bridge, mail/google ou public-contact

Règles:
- ne fais pas de refonte large;
- ne modifie pas le comportement métier sauf bug évident;
- ne désactive aucun test;
- ne crée pas de test superficiel;
- teste aussi les refus d'accès, entrées invalides, erreurs externes et cas limites;
- mock les dépendances externes;
- n'utilise aucun secret réel;
- lance une suite ciblée puis la suite pertinente si possible.

Avant modification, donne:
1. fichiers lus;
2. cible choisie;
3. risque sécurité testé;
4. tests prévus;
5. commande de validation prévue.

Après modification, donne:
1. fichiers modifiés;
2. tests ajoutés;
3. commande exécutée;
4. résultat;
5. risques ou limites restantes.
```
