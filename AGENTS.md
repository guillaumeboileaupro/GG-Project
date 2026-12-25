# GG-Project — instructions Codex

Ce dépôt coordonne `GG-API`, `GG-Front`, `GG-Shared` et `GG-Infra` comme sous-modules Git, ainsi que `GG-AI` directement. Les dépôts composants restent propriétaires de leur code et de leurs tests. Lire aussi `AGENT.md`; en cas de conflit, conserver la règle la plus restrictive.

## Méthode obligatoire

Appliquer le skill global `evidence-driven-development`, puis `agent-token-efficiency`. Une seule mission, un seul agent actif et au plus une PR ouverte pour le flux coordonné, sauf décision explicite du propriétaire.

- Vérifier branche, worktrees, modifications, PR et CI avant d'écrire. Réutiliser une branche existante.
- Diagnostiquer avant de corriger. Un TODO ancien n'est pas une preuve de défaut actuel.
- Ne développer que sur exigence explicite, défaut reproduit ou garde-fou applicable. Changement et tests minimaux.
- Claude mène un diagnostic seulement lorsqu'il est explicitement missionné; Codex développe ou corrige. Un prompt ne désigne qu'un responsable.
- Le propriétaire décide des priorités, estimations, fusions, déploiements et opérations sur secrets, données, réseau ou appareils.
- Distinguer `IMPLEMENTED`, `CI PASS`, `MERGED`, `INTEGRATION PASS`, `HARDWARE PASS`, `PARTIAL`, `FAIL` et `NOT RUN`.
- Ne jamais modifier les données réelles, supprimer un volume, déployer ou fusionner sans autorisation.
- Finir par : fichiers, SHA/PR, tests locaux, CI, matériel/environnement, risques, nettoyage, décisions et prochaine action.

## Portée par dépôt

- **GG-Front** : Angular 19, composants standalone, navigation/PWA et appels HTTP. Pas de règle métier serveur ni d'accès direct au stockage.
- **GG-API** : NestJS 11, JWT/ACL, services métier et accès fichiers. Le `JwtAuthGuard` global reste le défaut; seules les routes intentionnellement publiques utilisent `@Public()`.
- **GG-Shared** : source des contrats TypeScript communs. Construire `GG-Shared` avant les consommateurs; ne pas y placer de logique applicative.
- **GG-Infra** : Compose, Traefik, MongoDB, Redis, volumes, réseaux et secrets. Préserver l'isolation, la persistance et les profils optionnels.
- **GG-Project** : coordination, Make, scripts, documentation et CI transversale. `GG-AI` reste un service optionnel directement suivi ici.

Après un commit dans un sous-module, le pointeur racine doit être mis à jour séparément. Ne jamais déplacer une responsabilité entre dépôts sans justification et accord.

## Sécurité des fichiers et intégrations

Conserver le cloisonnement utilisateur, ACL, validation des chemins relatifs, limites type/taille, JWT, secrets hors Git et volumes privés. Aucun outil tiers ne reçoit un chemin interne, un jeton GG, un cookie ou un fichier privé sans consentement explicite et contrat vérifié.

Pour ArtCraft, suivre `docs/ARTCRAFT_INTEGRATION.md`. Distinguer lien externe, WebAssembly auto-hébergé, application native et véritable échange de fichiers. La présence d'une démo Web, d'un CLI ou d'un MCP ne prouve ni une API Angular/NestJS stable ni un flux de sauvegarde sûr.

## Skills

Charger seulement ce qui correspond à la mission :

- socle : `evidence-driven-development`, `agent-token-efficiency`;
- Git/CI : `git-worktree-pr-workflow`, `conventional-commits-pr`, `github-ci-diagnosis`;
- TypeScript/API : `typescript-no-any`, `api-contract-testing`, `solid-code-design`;
- données/infra : `database-migration-safety`, `docker-compose-operations`, `dependency-update-review`;
- sécurité : `hardware-safety`, `privacy-first-local-ai` si traitement sensible;
- suivi : `dashboard-maintenance`, `readme-todo-maintenance`, `development-reporting` lorsque leurs livrables s'appliquent.

Les skills projet historiques sous `.agents/skills/` restent des aides locales. Le skill `.agents/skills/gg-project-coordination/` porte uniquement les invariants propres aux sous-modules; il ne recopie pas les skills globaux.

## Contrôles

Commencer par le test ciblé, puis exécuter les contrôles imposés par la zone. La CI racine construit/teste Shared, API et Front, valide les graphes Compose CV et exécute un smoke test Compose isolé (`compose-smoke.yml`, projet `gg-project-demo`, données synthétiques, 26 contrôles HTTP); elle ne remplace ni un test fonctionnel complet, ni un test de matériel, ni une validation avec données réelles. Voir `docs/FUNCTIONAL_MATRIX.md` pour le niveau de preuve par fonction. Ne jamais lancer Compose, une installation ou un test avec données réelles pour une mission documentaire.
