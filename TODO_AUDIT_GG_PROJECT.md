# TODO audit — GG-Project (front/back/API/IA)

Suivi de l'audit complet du monorepo démarré le `2026-08-25`. Contexte complet dans l'historique de la conversation associée ; ce fichier ne garde que l'état factuel pour reprendre le travail sans tout relire.

## Fait

- [x] Audit initial (3 sous-agents parallèles) sur GG-Front, GG-API, GG-AI+GG-Shared.
- [x] `GG-Front` : `npm ci` désynchronisé corrigé (`@angular/core` tournait en 17.x alors que le lockfile ciblait 19.x).
- [x] `GG-Front` → `gg-shared` : lien de dépendance cassé réparé (sous-modules `stubs/personal-cloud-shared` et `stubs/GG-Shared` orphelins supprimés, 40 imports renommés, shim de types fictif supprimé) — a révélé un vrai décalage de contrat (`DriveFileDto`/`MailMessageDto`/`AuthTokenDto.expiresIn`/`PhotoDto.title` n'existaient pas côté API réelle).
- [x] `GG-Shared` : `FileItemDto` complété (`isFolder`, `parentId`, `type`) pour correspondre à ce que `GG-API` envoie réellement sur le fil.
- [x] `GG-API` : `npm audit` 44 → 0 vulnérabilités (`nodemailer` 8→9, `sharp` 0.33→0.35, **NestJS 10→11**, `googleapis` 128→176). Un vrai bug de rupture Express 5/`path-to-regexp` trouvé et corrigé (`:id([0-9a-fA-F]{24})` dans `vault`/`notes`, contrainte regex inline non supportée).
- [x] `GG-AI` `/analyze` : jeton partagé optionnel (`PHOTO_AI_SERVICE_TOKEN`) + limite de taille de payload (30 Mo par défaut). Câblé dans `GG-API` et les deux `docker-compose` de `GG-Infra`.
- [x] `GG-Infra` : `PHOTO_AI_SERVICE_TOKEN` propagé ; divergence de branche `main`/`origin/main` résolue (branche de sauvegarde poussée, rebase, conflit résolu en récupérant un commit de durcissement sécurité de juillet resté orphelin).
- [x] `GG-API` : `JwtAuthGuard` passé en garde global (`APP_GUARD`), opt-out explicite via `@Public()` sur les 13 routes réellement publiques (login/register/refresh/forgot-*, health, cv-public, partages publics, contact public, callbacks OAuth Google/LinkedIn). Validé en conditions réelles (401 sur routes protégées, logique métier normale sur routes publiques).
- [x] `GG-Front` : toutes les routes converties en `loadComponent` (lazy loading). Bundle initial 2,30 Mo → 748 Ko (transfert 420 Ko → 180 Ko), budget respecté. Corrigé au passage 2 assertions e2e obsolètes et arrêté le suivi git de `test-results/`.
- [x] Pagination généralisée : `contacts` (vraiment non bornée avant, plafond 500 ajouté), `drive`/`notes` (déjà paginés en interne, typés explicitement contre `PaginatedResponseDto` — a révélé un conflit `NoteContentType` enum backend vs union `gg-shared`).
- [x] `CLAUDE.md` créé à la racine (architecture, commandes par service, particularités découvertes pendant l'audit).

Décisions explicites de l'utilisateur :

- Migration Angular 19 → 20+ (seule vraie correction pour les CVE XSS/fuite de credentials côté Angular) : **reportée**, pas de patch mineur disponible sur la branche 19.x.
- Code mort `src/acl/` (`AclService`, `AuthorizationService`) côté `GG-API` : **laissé en l'état**, l'utilisateur veut décider plus tard s'il le réactive (le vrai système utilisé est `AclRulesService`, déjà testé).
- `groups.service.ts` (route `/groups`) et le calendrier : **volontairement pas paginés** — le premier n'a aucun appelant réel, le second est interrogé par plage de dates, pas par page.

## Reste à faire

- [ ] **Découpage des "God Objects" `GG-Front`** : `api.service.ts` (2448 lignes, tous les domaines métier dans un seul service — le pattern `notes-api.service.ts`/`calendar-api.service.ts` existe déjà et est à généraliser), `password-vault.component.ts` (2351 lignes), `photos.component.ts` (1572 lignes), `my-cv-list.component.ts` (1244 lignes), `monitoring.component.ts` (1197 lignes). Gros chantier, plusieurs heures, risque de régression sur toute l'app — non démarré.
- [ ] **Versioning API `/api/v1`** : changement cassant, touche `GG-API` (préfixe + `VersioningType.URI`), `GG-Front` (`endpoints.ts`, proxys), potentiellement les règles de routing Traefik dans `GG-Infra`. Non démarré, à traiter avec précaution (checkpoints/tests à chaque étape comme pour le reste de cet audit).
- [ ] Migration Angular 19 → 20+ pour corriger les CVE XSS (`@angular/core`, `@angular/common`, `@angular/compiler`, `@angular/service-worker`) — reportée, voir décision ci-dessus.
- [ ] Décider du sort de `src/acl/`/`AuthorizationService` (`GG-API`) — supprimer ou réactiver.
- [ ] Enrichir Swagger (`@ApiOperation`/`@ApiResponse`) sur les endpoints publics — signalé dans l'audit initial, pas traité.
- [ ] Transactions Mongo sur les opérations multi-collections sensibles (groupes/memberships/ACL, albums/images) — signalé dans l'audit initial, pas traité.
- [ ] Vérifier l'exposition du socket Docker dans le déploiement (le `Dockerfile` de `GG-API` installe `docker.io`/`docker-compose` dans l'image runtime) — signalé dans l'audit initial, pas vérifié.
- [ ] Couverture de tests généralement basse sur `GG-API` (~44 % au dernier relevé) — seuls des tests ciblés ont été ajoutés en cours de route (`jwt-auth.guard.spec.ts`), pas de campagne de couverture.

## Repère pour reprendre

Tout le travail listé dans « Fait » est committé (auteur : `guillaumeboileaupro`, sans co-auteur Claude) sur `main`/`master` dans chaque sous-module, avec les pointeurs de sous-module mis à jour dans le dépôt racine. Rien n'a été poussé vers `origin` à ce stade, sauf deux branches de sauvegarde (`backup-api-work-20260825`, `backup-infra-work-20260825`).
