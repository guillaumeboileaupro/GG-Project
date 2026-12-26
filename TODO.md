# GG-Project - TODO

## Charge immédiate - 24 décembre 2026

**2 à 3 h de travail actif estimées pour la mise en ligne personnelle**, selon le périmètre du [plan de mise en ligne](PLAN_MISE_EN_LIGNE.md). Les cinq dépôts restent publics comme vitrine technique ; aucune évolution fonctionnelle, aucune privatisation et aucune réécriture d'historique ne sont lancées. La qualification des conditions réelles d'hébergement reste nécessaire. Le développement ultérieur n'est pas compris dans cette estimation.

Mise à jour : 24 décembre 2026.

**Priorité immédiate : finaliser la mise en ligne du code existant. Le développement fonctionnel et les refontes sont reportés.** Le [plan de mise en ligne](PLAN_MISE_EN_LIGNE.md) pilote les travaux jusqu'au GO de publication. Le [plan de développement](TODO_SPEC_DEV.md) conserve les travaux ultérieurs.

## Clôture de la mission (26 décembre 2026)

Les 15 tâches de la mission (T01 à T15) et les demandes suivantes sont faites. Le 26 décembre 2026, aucune PR n'était ouverte dans les cinq dépôts et la CI de `main` était verte à `a2e4620`.

Demandes traitées après T15 :

- [x] correctif de mémoire de la CI pour `nest build` (#37) ;
- [x] mise à jour de l'état du projet (#39) ;
- [x] fusion d'`AGENT.md` avec son doublon, puis suppression du doublon (#40) ;
- [x] suppression du code ACL inutilisé de GG-API (GG-API#7, #41) ;
- [x] suppression des branches fusionnées, locales et distantes, dans les cinq dépôts. Les branches non fusionnées sont conservées.

Bilan : [état du projet](docs/PROJECT_STATUS.md). Suite : [backlog](docs/DEVELOPMENT_BACKLOG.md).

Limites restantes, déjà documentées :

- couverture de tests : l'objectif historique de 95 % n'est pas atteint ; l'API est à 44,7 % en statements ;
- fonctionnalités : 6 sont bloquées par des identifiants externes et 10 n'ont aucun test ([matrice](docs/FUNCTIONAL_MATRIX.md)).

Actions restantes, hors code, qui relèvent du propriétaire :

- [ ] Faire tourner le secret Google et les autres identifiants encore en service.
- [x] Activer la détection de secrets sur les cinq dépôts : secret scanning et push protection activés le 2026-12-26 (confirmé par l'API GitHub ; 0 alerte ouverte à l'activation).
- [ ] Décider d'une purge de l'historique de GG-Project, puis demander à GitHub Support de purger les anciennes références de PR.
- [ ] Mener l'évaluation RGPD.

## Mission de qualification T01 à T15 (23 au 25 décembre 2026)

Point d'entrée du suivi. Bilan : [état du projet](docs/PROJECT_STATUS.md). Tests : [rapport](docs/TEST_REPORT.md). Suite : [plan](DEV_PLAN.md) et [backlog](docs/DEVELOPMENT_BACKLOG.md).

Aucune tâche n'avait d'estimation préalable : la colonne Estimation l'indique. Les temps réels sont mesurés sur le journal de session, en heures UTC pour les fenêtres. Faute d'horodatage complet, T12 et T13 sont non mesurées.

| ID | Priorité | Dépendances | Agent | Statut | Estimation | Temps réel | PR | CI | Preuves |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T01 | P0 | — | Claude | Fait | non estimée | ≈ 7 min | — | — | Sauvegarde hors dépôt (branches, stashes, fichiers non suivis) |
| T02 | P0 | T01 | Claude | Fait | non estimée | ≈ 15 min | #23, GG-API#5, GG-Front#6, GG-Shared#1, GG-Infra#5 | Vert | Clone neuf ; travaux non publiés restaurés |
| T03 | P0 | T02 | Claude | Fait, actions du propriétaire ouvertes | non estimée | ≈ 1 h 05 | #26, #28, GG-Infra#6 | Vert | [Audit public](docs/SECURITY_PUBLICATION_AUDIT.md) ; jetons révoqués (HTTP 401) |
| T04 | P1 | T03 | Claude | Fait | non estimée | ≈ 25 min | #27 | Vert | Artefacts seulement en cas d'échec, conservés 3 jours |
| T05 | P0 | T03, T04 | Claude | Fait | non estimée | ≈ 10 min | #22, #25, GG-API#6 | Vert | Sous-modules anonymes, sans PAT ([audit CI](docs/CI_CD_AUDIT.md)) |
| T06 | P1 | T02 | Claude | Fait | non estimée | ≈ 20 min | — | — | Pointeurs de sous-modules vérifiés |
| T07 | P1 | T05, T06 | Claude | Fait | non estimée | ≈ 50 min | #20, #21, #29, #30 fusionnées ; #19, #24 fermées | Vert | Fusions et fermetures autorisées par le propriétaire |
| T08 | P0 | T07 | Claude | Fait | non estimée | ≈ 1 h 45 écoulées (12:45–14:28), temps actif non isolé | GG-Infra#7, #31 | Vert | Clone anonyme récursif |
| T09 | P0 | T08 | Claude | Fait | non estimée | ≈ 25 min | #32 | Vert | API 513/513, front 504/504, Shared 5/5 |
| T10 | P0 | T09 | Claude | Fait | non estimée | ≈ 2 h 10 avec T11 (14:54–17:03) | #33, GG-Infra#8 à #12 | Vert (test de pile 26/26) | [Installation](docs/INSTALLATION.md) |
| T11 | P1 | T09 | Claude | Mesuré ; objectif de 95 % non atteint | non estimée | inclus dans T10 | — | — | API 44,55 % ; front 98,8 % sur les fichiers instrumentés seulement |
| T12 | P1 | T10, T11 | Claude | Fait | non estimée | non mesuré | #34 | Vert | [Architecture](docs/ARCHITECTURE.md), Mermaid rendu |
| T13 | P1 | T10, T11 | Claude | Fait | non estimée | non mesuré | #35 | Vert sur la PR | [Matrice fonctionnelle](docs/FUNCTIONAL_MATRIX.md) |
| T14 | P1 | T12, T13 | Claude | Fait | non estimée | ≈ 8 min | #36 | Vert | AGENTS.md, CLAUDE.md, skills docker et testing |
| T15 | P1 | T14 | Claude | Fait | non estimée | ≈ 15 min | #37, #38 | Vert sur `main` (`abd1192`) | Ce tableau et les documents liés |

## État de référence vérifié

- Les cinq dépôts GG sont déjà publics. La visibilité publique ne constitue pas une qualification de publication.
- La branche `main` de GG-Project est retenue comme candidat initial : `9dcb5756e19b6016324e72ee9ed46c74ec5afa4a` (PR #22 intégrée).
- CI [Monorepo](https://github.com/guillaumeboileaupro/GG-Project/actions/runs/51474772748) et [CV Agent API](https://github.com/guillaumeboileaupro/GG-Project/actions/runs/51474772824) : succès sur ce candidat.
- Tests observés le 24 décembre 2026 sur un clone neuf : GG-API 513 tests et 56 suites ; GG-Front 504 ; GG-Shared 5 ; test de pile Compose 26/26. Couverture API : statements 44,55 %, branches 38,08 %. Couverture front : 98,8 % sur les seuls fichiers instrumentés ; 61 fichiers sur 129 ne sont pas mesurés. Le seuil ciblé du CV Agent ne représente pas la couverture générale ([rapport](docs/TEST_REPORT.md)).
- La PR #21 est fusionnée dans `main` (`e7e9e737a6fe76883dd626e890728140f0c47d2a`). Les autres PR ne sont pas toutes des prérequis à la mise en ligne.
- Licence Apache-2.0 choisie par le propriétaire le 24 décembre 2026 ; fichiers LICENSE et NOTICE ajoutés aux branches par défaut des cinq dépôts dans le cadre de la qualification. Les droits des contenus tiers restent à vérifier.
- Le clone anonyme récursif et le démarrage isolé de la pile sont validés (T08, T10). Les pointeurs de sous-modules de `main` sont GG-API `1ce3aa3`, GG-Front `552bc45`, GG-Shared `10e44f5` et GG-Infra `fc45269`.

## Priorité P0 - Mise en ligne

Les preuves et critères détaillés sont dans le [plan de mise en ligne](PLAN_MISE_EN_LIGNE.md). Ne cocher qu'après vérification, avec date et révision.

- [x] PUB-01 - Identifier les cinq dépôts, les quatre sous-modules et le candidat initial.
- [ ] PUB-02 - Confirmer la révocation ou rotation des identifiants concernés et vérifier la confidentialité des données et exports.
  - [x] 2026-12-24 : jetons d'accès personnels GitHub concernés révoqués (refus HTTP 401 vérifié) ; secret Actions `SUBMODULES_PAT` supprimé ; identifiants retirés de la configuration Git locale.
  - [x] 2026-12-24 : secrets applicatifs locaux tournés (JWT, refresh, Redis, MongoDB, Traefik, Mailu) ; mot de passe MongoDB synchronisé et vérifié.
  - [ ] **Plus tard — Google** : générer un nouveau *client secret* OAuth dans Google Cloud Console, révoquer l'ancien, mettre à jour `GOOGLE_CLIENT_SECRET` dans les `.env`, puis revalider la connexion Google et la synchronisation des contacts et de Gmail (voir `docs/GOOGLE_OAUTH.md`). Prévoir aussi la rotation de `GOOGLE_TOKEN_ENCRYPTION_SALT` et de `SESSION_SECRET`, avec un rechiffrement des données concernées.
- [ ] PUB-03 - Auditer les historiques et surfaces publiques ; traiter les résultats avant qualification.
  - [x] 2026-12-24 : audit fait ([version publique](docs/SECURITY_PUBLICATION_AUDIT.md)) ; données retirées du suivi (#26, GG-Infra#6).
  - [ ] Propriétaire : décision sur la purge de l'historique de GG-Project, purge des anciennes références de PR par GitHub Support, activation du secret scanning (encore désactivé le 2026-12-25).
- [ ] PUB-04 - Apache-2.0 retenue et ajoutée aux cinq branches par défaut ; confirmer la provenance et les droits des médias, données et dépendances ainsi que la cohérence de la distribution aux SHA retenus.
- [ ] PUB-05 - Valider la configuration publique et les instructions sans données ni infrastructure personnelles.
- [x] PUB-06 - Tester un clone propre récursif, les SHA des sous-modules, le build et le démarrage isolé. Trier les PR par nécessité réelle pour la livraison.
  - [x] 2026-12-24 : clone anonyme, build et tests (T08, T09), test de pile Compose 26/26 (GG-Project#33, GG-Infra#7 à #12) ; PR triées (T07).
- [ ] PUB-07 - Bilan des contrôles, puis décision GO/NO-GO du propriétaire.
- [ ] PUB-08 - Après accord, qualifier une version, vérifier la distribution anonyme et actualiser les liens publics.

## Après mise en ligne - développement reporté

- [x] Réévaluer les PR techniques ouvertes : GG-Shared #1, GG-API #5, GG-Front #6, GG-Infra #5 et GG-Project #23 fusionnées ; GG-Project #24 fermée (2026-12-24).
- [ ] Suivre le [backlog priorisé](docs/DEVELOPMENT_BACKLOG.md).
- [ ] Reprendre le [plan de développement](TODO_SPEC_DEV.md) avec un ordre recalé sur la version livrée.
- [ ] Revoir les [écarts Settings, Shares et Notes](TODO_GG_PROJECT_SETTINGS_SHARES_NOTES.md) sur les révisions effectivement retenues.
- [ ] Réexaminer la documentation complémentaire, les modules optionnels et la couverture globale.
- [ ] Planifier les travaux suivants avec le propriétaire, sans déclencher de développement maintenant.

Une correction strictement nécessaire à la confidentialité, à la sécurité ou à la reproductibilité du candidat relève de P0, après identification et validation du périmètre. Aucun nouveau module ni fusion de confort n'est requis pour terminer la publication. Le déploiement d'un service exposé constitue une décision séparée.

## Backlog historique de couverture - conservé pour la reprise

Les chiffres, cases cochées, lots, ordres et recommandations ci-dessous proviennent des travaux antérieurs et ne sont pas une mesure de la version actuelle. Ils ne constituent pas des conditions de publication. L'objectif à terme de 95 % est conservé sans modification des seuils CI déjà en vigueur ; les preuves seront recalculées lors de la reprise du développement.

## Objectif historique de couverture

Atteindre un minimum de `95%` de couverture sur tout le périmètre applicatif visé, sans casser l'existant et en gardant des tests lisibles, ciblés et maintenables.

## État historique (non revalidé)

- `scripts/desktop/local-launcher`
  - Lines: `98.74%`
  - Branches: `95.50%`
  - Functions: `95.74%`
  - statut:
    - seuil minimum de `95%` atteint sur les lignes, branches et fonctions
    - garde-fou automatisé disponible avec `make test-local-launcher`
    - serveur HTTP, erreurs, sélection et exclusion des ports, normalisation des URL, modes local/production et ouverture Firefox couverts
- `GG-Front`
  - Statements: `98.74%`
  - Branches: `95.01%`
  - Functions: `99.18%`
  - Lines: `99.38%`
  - statut:
    - lot 1 bien relancé
    - base de tests front stabilisée
    - détection automatique de `CHROME_BIN` ajoutée
    - launcher Karma `ChromeHeadlessNoSandbox` ajouté pour fiabiliser les runs locaux/sandboxés
    - `core/api` monté à `99.79%` statements, `96.12%` branches, `100%` functions et `99.78%` lines
    - `api.service.ts` monté à `99.76%` statements, `96.1%` branches, `100%` functions et `99.74%` lines
    - `endpoints.ts` couvert à `100%`
    - `layout.service.ts`, `shell.component.ts`, `topbar.component.ts` et `sidebar.component.ts` maintenant largement couverts
    - `core/layout` monté à `98.34%` statements, `93.33%` branches, `96.1%` functions et `99.02%` lines
    - `sidebar.component.ts` couvert à `100%` statements/functions/lines et `95.65%` branches
    - `core/auth` monté à `96.66%` statements, `89.04%` branches, `98.8%` functions et `97.4%` lines
    - `auth.service.ts` monté à `97.11%` statements, `90.9%` branches, `98%` functions et `97.97%` lines
    - `auth.interceptor.ts` monté à `93.33%` statements, `83.33%` branches, `100%` functions et `94.44%` lines
    - `core/config` et `app-config.service.ts` montés à `100%` statements, `95.23%` branches, `100%` functions et `100%` lines
    - `core/utils` monté à `98.62%` statements, `91.8%` branches, `100%` functions et `100%` lines
    - `asset.util.ts` monté à `90%` statements, `90.9%` branches, `100%` functions et `100%` lines
    - `date.util.ts` monté à `98.27%` statements, `81.81%` branches, `100%` functions et `100%` lines
    - `filename.util.ts` couvert à `100%`
    - `i18n.service.ts` couvert à `100%`
    - `user-name.util.ts` couvert à `100%`
    - `core/ui` monté à `99.13%` statements, `94.44%` branches, `100%` functions et `100%` lines
    - `breadcrumbs.component.ts` couvert à `100%`
    - `menu.component.ts` monté à `98.18%` statements, `94.11%` branches, `100%` functions et `100%` lines
    - `dialog-container.component.ts` couvert à `100%`
    - `snackbar-container.component.ts` couvert à `100%` statements/functions/lines
    - `core/media` et `global-audio-player.service.ts` couverts à `100%`
    - `core/theme` et `theme.service.ts` couverts à `100%`
    - `features/auth` monté à `99.6%` statements, `98%` branches, `100%` functions et `99.59%` lines
    - `google-callback.component.ts`, `register.component.ts`, `forgot-password.component.ts` et `reset-password.component.ts` couverts à `100%`
    - `login.component.ts` monté à `98.92%` statements, `94.28%` branches, `100%` functions et `98.92%` lines
    - `features/drive` monté à `96.48%` statements, `87.56%` branches, `98.13%` functions et `97.77%` lines
    - `drive.component.ts` monté à `96.48%` statements, `87.56%` branches, `98.13%` functions et `97.77%` lines
    - `features/drive/components` monté à `99.27%` statements, `98.26%` branches, `100%` functions et `100%` lines
    - `drive-tree.component.ts` monté à `98.38%` statements, `95.91%` branches, `100%` functions et `100%` lines
    - `file-grid.component.ts` couvert à `100%`
    - `file-table.component.ts` couvert à `100%`
    - `features/settings/settings.component.ts` couvert à `100%`
    - `features/settings/services` couvert à `100%`
    - `settings.service.ts` couvert à `100%`
    - `user-profile.service.ts` couvert à `100%`
    - `features/settings/sections` monté à `98.89%` statements, `98.16%` branches, `98.29%` functions et `99.25%` lines
    - `appearance-section.component.ts`, `notifications-section.component.ts` et `security-section.component.ts` couverts à `100%`
    - `account-section.component.ts` couvert à `100%`
    - `advanced-section.component.ts` monté à `99.33%` statements, `97.29%` branches, `100%` functions et `100%` lines
    - `google-section.component.ts` monté à `97.18%` statements, `100%` branches, `94.44%` functions et `96.96%` lines
    - `privacy-section.component.ts` couvert à `100%`
    - `profile-section.component.ts` monté à `98.11%` statements, `96%` branches, `96%` functions et `98.96%` lines
    - `share-panel.component.ts` monté à `100%` statements, `98%` branches, `100%` functions et `100%` lines
    - `features/albums` monté à `100%` statements, `100%` branches, `100%` functions et `100%` lines
    - `albums.component.ts` couvert à `100%`
    - `features/notes` monté à `99.24%` statements, `92.1%` branches, `98.96%` functions et `99.57%` lines
    - `notes.component.ts` monté à `99.55%` statements, `92.06%` branches, `98.63%` functions et `100%` lines
    - `notes-api.service.ts` monté à `97.22%` statements, `92.3%` branches, `100%` functions et `96.77%` lines
    - `notes-state.service.ts` couvert à `100%`
    - `features/photos/raw-develop` monté à `97.46%` statements, `89.26%` branches, `99.06%` functions et `99.33%` lines
    - `raw-develop.component.ts` monté à `96.88%` statements, `90.22%` branches, `98.52%` functions et `99.18%` lines
    - `raw-develop.service.ts` couvert à `100%` statements, `94.44%` branches, `100%` functions et `100%` lines
    - `raw-develop.util.ts` couvert à `100%` statements, `96.15%` branches, `100%` functions et `100%` lines
    - `features/photos/photos.component.ts` monté à `98.84%` statements, `97.3%` branches, `99.15%` functions et `99.52%` lines
    - jalon 2 front atteint sur statements et lines
    - jalon 3 front atteint sur statements et lines
    - jalon 4 front atteint sur statements, branches, functions et lines
- `GG-API`
  - Statements: `99.04%`
  - Branches: `95.32%`
  - Functions: `98.01%`
  - Lines: `99.68%`
  - statut:
    - lot 2 terminé sur les quatre métriques
    - lot 5 terminé sur les quatre métriques globales
    - `auth` monté à `99.1%` statements, `95.31%` branches, `100%` functions et `99.52%` lines
    - `auth.controller.ts` couvert à `100%`
    - `auth.service.ts` monté à `99.26%` statements, `95.83%` branches, `100%` functions et `99.25%` lines
    - jalon 1 API atteint
    - jalon 4 API atteint sur les `statements`, `branches`, `functions` et `lines`
    - `vault.service.ts` couvert à `100%` statements/functions/lines et `98.63%` branches
    - `ephemeral-state.service.ts` monté à `100%`
    - `files.service.ts` monté à `99.01%` statements, `98.24%` branches, `97.29%` functions et `100%` lines
    - `storage.service.ts` monté à `99.16%` statements, `96.55%` branches, `100%` functions et `100%` lines
    - `vault` monté à `99.81%` statements, `95.22%` branches, `98.38%` functions et `100%` lines
    - `vaultwarden-bridge.service.ts` monté à `99.7%` statements, `94.09%` branches, `97.29%` functions et `100%` lines
    - `admin/acl-rules.service.ts` monté à `97.33%` statements, `94.11%` branches, `100%` functions et `96.36%` lines
    - `config.ts` remonté à `92.36%` statements, `93.8%` branches, `100%` functions et `100%` lines
    - `error-log.service.ts` couvert à `100%` sur les quatre métriques
    - `storage-volumes.ts` couvert à `100%` statements/functions/lines et `96.77%` branches
    - `upload-temp.ts` couvert à `100%`
    - `security-event.service.ts` monté à `100%` statements/functions/lines et `97.5%` branches
    - `multer-exception.filter.ts` couvert à `100%`
    - `files.controller.ts` monté à `100%` statements/functions/lines et `92.85%` branches
    - `storage.controller.ts` monté à `100%` statements/functions/lines et `97.72%` branches
    - `monitoring.service.ts` remonté à `99.54%` statements, `94.14%` branches, `98.33%` functions et `100%` lines
    - `config.validation.ts` couvert à `100%` statements/functions/lines et `92.3%` branches
    - `users.service.ts` couvert à `100%` statements/functions/lines et `97.14%` branches
    - `mfa.util.ts` monté à `97.29%` statements, `71.42%` branches, `100%` functions et `100%` lines
- `GG-Shared`
  - base de tests runtime créée
  - lot 3 démarré

## Avancement historique (non revalidé)

- terminé:
  - doc de lancement des tests ajoutée au root, au front et à l'API
  - `coverage/` ignoré dans le front et dans l'API
  - `coverage/` ignoré dans le shared
  - tests front ajoutés sur:
    - `core/auth`
    - `core/api`
    - `features/photos/raw-develop`
    - `core/config`
    - `core/layout`
    - `core/theme`
    - `core/utils`
    - `core/api`
  - tests API ajoutés sur:
    - `acl-rules.service`
    - `auth.controller`
    - `auth.service`
    - `mfa.util`
    - `files.controller`
    - `storage.controller`
    - `files.service`
    - `storage.service`
    - `monitoring.service`
    - `users.service`
    - `vault.service`
    - `vaultwarden-bridge.service`
    - `security-event.service`
    - `ephemeral-state.service`
    - `error-log.service`
    - `config`
  - base de tests shared ajoutée sur:
    - `common/errors`
    - `common/api-response`
    - `common/json-value`
    - `common/pagination`
    - `index`
- en cours:
  - rien de bloquant sur `front` ou `api`: les seuils globaux `95%` sont atteints
  - `shared` reste à surveiller seulement si du runtime exécutable supplémentaire apparaît
- non commencé:
  - aucun des gros leviers API prioritaires n'est totalement vierge

## Périmètre retenu

- `tout`
- inclus:
  - `scripts/desktop/local-launcher`
  - `GG-Front`
  - `GG-API`
  - `GG-Shared`
- exclus seulement si explicitement justifié plus tard:
  - fichiers purement générés
  - artefacts de build
  - code mort identifié puis supprimé

## Cible de couverture

- seuil cible:
  - `95%` statements
  - `95%` branches
  - `95%` functions
  - `95%` lines
- le seuil s'applique aussi à tout nouveau code exécutable ajouté à la racine, notamment `scripts/desktop/local-launcher`
- règle pragmatique pour les branches:
  - `95%` branches reste une cible de finition
  - ne pas bloquer un lot uniquement sur des branches défensives peu réalistes
  - prioriser les branches métier, sécurité, permissions, erreurs utilisateur et flux critiques
  - documenter les branches techniques restantes si les couvrir exige des mocks excessifs ou fragiles
- niveau d'évaluation:
  - à terme: global par sous-repo
  - idéalement ensuite: garde-fous par dossier critique

## Jalons globaux

- Jalon 1
  - front >= `40%`
  - api >= `55%`
  - shared: base de tests créée
- Jalon 2
  - front >= `65%`
  - api >= `75%`
  - shared >= `70%`
- Jalon 3
  - front >= `80%`
  - api >= `85%`
  - shared >= `85%`
- Jalon 4
  - front >= `95%`
  - api >= `95%`
  - shared >= `95%`

## Découpage pas à pas

## Suivi synthétique des lots

- `Lot 0 - Base de référence`: fait
- `Lot 1 - Front core`: bien avancé
  - `core/utils` est repassé au-dessus de `95%` statements/functions/lines avec `filename.util.ts`, `i18n.service.ts` et `user-name.util.ts` couverts à `100%`
  - `core/ui` est repassé au-dessus de `95%` statements/functions/lines avec `breadcrumbs.component.ts` couvert à `100%`
  - `core/media` est couvert à `100%`
  - `core/theme` est couvert à `100%`
- `Lot 2 - API auth + files + storage`: terminé
  - `auth.controller.ts` est à `100%`
  - `auth.service.ts`, `files.service.ts` et `storage.service.ts` sont au-dessus de `95%` statements/lines
  - `auth.service.ts` est au-dessus de `95%` branches
  - `storage.service.ts` est à `100%` functions/lines
  - `files.service.ts` est remonté à `98.24%` branches
  - `storage.service.ts` est remonté à `96.55%` branches
- `Lot 3 - Shared`: base faite, à compléter seulement si du vrai runtime apparaît
- `Lot 4 - Front features à fort rendement`: bien avancé
  - `features/auth`, `features/drive`, `features/settings/services`, plusieurs sections `settings`, `share-panel`, `features/albums`, `features/notes`, `features/photos/raw-develop` et `features/photos/photos.component.ts` sont largement couverts
  - `google-callback.component.ts`, `register.component.ts`, `forgot-password.component.ts` et `reset-password.component.ts` sont couverts à `100%`, ce qui remonte `features/auth`
  - `raw-develop.component.spec.ts` couvre maintenant les ajustements locaux masqués, l'overlay et les guards de preview
  - `settings.service.ts` et `user-profile.service.ts` sont couverts à `100%`, ce qui remonte `features/settings/services` à `100%`
- `Lot 5 - API modules restants`: terminé
  - `vault` est au-dessus de `95%` statements/lines
  - `monitoring.service.ts` est au-dessus de `95%` statements/functions/lines
  - `vault.service.ts` est à `100%` statements/functions/lines et `98.63%` branches
  - `monitoring.service.ts` et `vaultwarden-bridge.service.ts` sont désormais tous les deux au-dessus de `94%` branches
- `Lot 6 - Front composants complexes`: bien avancé
  - `albums.component.ts` est couvert à `100%`
  - `notes.component.ts` est remonté au-dessus de `92%` branches
  - `share-panel.component.ts`, `advanced-section.component.ts` et `raw-develop.service.ts` ont reçu des tests de branches ciblés
- `Lot 7 - Finition et seuils`: en cours
  - seuil global front `95%` atteint sur les quatre métriques
  - seuil global API `95%` atteint sur les quatre métriques
  - seuil bloquant du lanceur local ajouté à la CI

### Lot 0 - Base de référence

- Relever la couverture courante de:
  - `GG-Front`
  - `GG-API`
  - `GG-Shared`
- Figer les commandes de test et de couverture.
- Vérifier que les suites sont reproductibles localement.
- Livrable:
  - un état de référence stable avant toute nouvelle montée en couverture
- statut:
  - fait pour `GG-Front`
  - fait pour `GG-API`
  - fait pour `GG-Shared`

### Lot 1 - Front `core`

- Cible:
  - `GG-Front/src/app/core`
- Sous-zones:
  - `core/auth`
  - `core/api`
  - `core/utils`
  - `core/layout`
  - `core/theme`
  - `core/ui` si logique testable
- Priorité:
  - services
  - guards
  - interceptors
  - helpers purs
  - composants simples à état limité
- Livrable:
  - front `core` largement couvert
  - premiers gains rapides sur la couverture front globale
- statut:
  - bien avancé
- réalisé:
  - `auth.service.spec.ts`
  - `auth.service.spec.ts` étendu sur état initial, init déjà chargée, init concurrente, restauration par refresh et échec complet de restauration
  - `auth.service.spec.ts` finalisé sur session sans token, refresh sans access token, logout distant en erreur, cookie CSRF invalide/manquant et rôle admin via `role`
  - `token-storage.service.spec.ts`
  - `admin.guard.spec.ts`
  - `auth.guard.spec.ts`
  - `feature.guard.spec.ts`
  - `auth.interceptor.spec.ts`
  - `auth.interceptor.spec.ts` étendu sur absence de cookie CSRF, token de refresh en fallback et refresh sans access token
  - `api.service.spec.ts`
  - `endpoints.spec.ts`
  - `local-proxy.interceptor.spec.ts`
  - `app-config.service.spec.ts`
  - `app-config.service.spec.ts` étendu sur les URLs hors localhost, les fallbacks de clé Maps et les URLs Vaultwarden dérivées du hostname runtime
  - `dialog.service.spec.ts`
  - `dialog-container.component.spec.ts`
  - `snackbar.service.spec.ts`
  - `snackbar-container.component.spec.ts`
  - `button.component.spec.ts`
  - `icon-button.component.spec.ts`
  - `empty-state.component.spec.ts`
  - `progress-bar.component.spec.ts`
  - `menu.component.spec.ts`
  - `menu.component.spec.ts` étendu sur retours anticipés, resize/scroll et repositionnement viewport
  - `breadcrumbs.component.spec.ts`
  - `global-audio-player.service.spec.ts`
  - `forgot-password.component.spec.ts`
  - `google-callback.component.spec.ts`
  - `register.component.spec.ts`
  - `reset-password.component.spec.ts`
  - `layout.service.spec.ts`
  - `shell.component.spec.ts`
  - `sidebar.component.spec.ts`
  - `topbar.component.spec.ts`
  - `theme.service.spec.ts`
  - `clipboard.util.spec.ts`
  - `asset.util.spec.ts`
  - `date.util.spec.ts`
  - `filename.util.spec.ts`
  - `i18n.service.spec.ts`
  - `user-name.util.spec.ts`
  - wrapper `scripts/run-angular-tests.mjs`
  - config `karma.conf.cjs` avec launcher headless no-sandbox
- reste à faire:
  - guards et interceptors hors `core/auth`
  - composants simples restants hors layout

### Lot 2 - API `auth + files + storage`

- Cible:
  - `GG-API/src/auth`
  - `GG-API/src/files`
  - `GG-API/src/storage`
- Priorité:
  - services métier
  - validateurs
  - branches d'erreur
  - permissions
  - retours anticipés
- Livrable:
  - hausse sensible de la couverture API
  - sécurisation des flux critiques
- statut:
  - bien avancé
- réalisé:
  - `auth.controller.spec.ts`
  - `auth.service.spec.ts` étendu
  - `mfa.util.spec.ts`
  - `files.controller.spec.ts`
  - `storage.controller.spec.ts`
  - `files.service.spec.ts`
  - `storage.service.spec.ts`
  - `monitoring.service.spec.ts`
  - `users.service.spec.ts`
  - `vault.service.spec.ts`
  - `vaultwarden-bridge.service.spec.ts`
  - `storage.service.spec.ts` étendu sur symlinks, upload inter-device, chemins invalides et erreurs filesystem inattendues
  - `vaultwarden-bridge.service.spec.ts` étendu sur auto-provision, erreurs de provisioning, parsing CSV, réponses Vaultwarden et helpers privés stables
  - `monitoring.service.spec.ts` étendu sur fallbacks système, sessions, `df`, absence de disques et helpers numériques
  - `files.service.spec.ts` étendu sur erreurs ZIP, upload inter-device, flux read stream, suppression/déplacement de dossiers et garde-fous de chemins
  - `storage.service.spec.ts` étendu sur redondance move/delete, suppression fichier/dossier, EXDEV dossier, listage en race condition et garde anti-évasion
  - `files.service.spec.ts` étendu sur tri dossier/fichier, defaults de config, extraction ZIP complète, MIME additionnels et helpers privés de fallback
  - `storage.service.spec.ts` étendu sur volumes non par défaut, helpers MIME/path/name, fallbacks de propriétaire et erreurs rename non-`EXDEV`
  - `auth.service.spec.ts` étendu sur bootstrap admin, MFA invalide, refresh reuse, reset password incomplet et SMTP sans credentials
  - `auth.controller.spec.ts` étendu sur refresh bearer, cookies sécurisés, erreur service, requestId, mode reset par défaut et helpers privés de refresh
  - `auth.service.spec.ts` étendu sur helpers défensifs, erreurs bootstrap non-`Error`, displayName par défaut, `safeEmail`/`safeIp`, erreurs `bcrypt.compare` et MFA vide
- reste à faire:
  - `auth.controller.ts` est désormais couvert à `100%`
  - `auth.service.ts` est désormais au-dessus du seuil `95%` statements/branches/functions/lines
  - `files.service.ts` est désormais au-dessus de `97%` statements et `92%` branches
  - `storage.service.ts` est désormais au-dessus de `98%` statements et `94%` branches
  - il reste seulement des branches faibles sur `files.service.ts` et `storage.service.ts` si on exige `95%` branches par fichier

### Lot 3 - Shared

- Cible:
  - `GG-Shared`
- Travail:
  - créer une vraie base de tests
  - identifier le code réellement exécutable
  - couvrir helpers et transformations
- Livrable:
  - première couverture mesurable sur `shared`
  - clarification de ce qui est purement typé vs réellement exécutable
- statut:
  - démarré
- réalisé:
  - vraie base de tests ajoutée
  - scripts `test` et `test:cov` configurés
  - validation du runtime exécutable réel du package
- reste à faire:
  - identifier s'il faut ajouter d'autres helpers runtime plutôt que surtester des DTO purement typés

### Lot 4 - Front `features` à fort rendement

- Cible:
  - `features/auth`
  - `features/settings`
  - `features/albums`
  - `features/notes`
  - services/stores des features
- Priorité:
  - logique de formulaires
  - logique de store
  - gestion d'erreurs
  - branches métier
- Livrable:
  - montée du front vers les jalons 2 puis 3
- statut:
  - bien avancé
- réalisé:
  - `login.component.spec.ts`
  - `login.component.spec.ts` étendu sur OTP, erreurs de connexion, inscription, approbation admin, conflit `409` et auto-login
  - `forgot-password.component.spec.ts`
  - `register.component.spec.ts`
  - `reset-password.component.spec.ts`
  - `google-callback.component.spec.ts`
  - `upload-dropzone.component.spec.ts`
  - `folder-tree.component.spec.ts`
  - `file-grid.component.spec.ts`
  - `file-table.component.spec.ts`
  - `settings.component.spec.ts`
  - `settings.service.spec.ts`
  - `settings.service.spec.ts` étendu sur les préférences par défaut, les flags UI désactivés et les erreurs storage/document
  - `settings.service.spec.ts` étendu sur `resetApp`, suppression ciblée du storage applicatif, garde des clés externes et erreur d'énumération storage
  - `user-profile.service.spec.ts`
  - `drive-tree.component.spec.ts`
  - `drive-tree.component.spec.ts` étendu sur toggles, actions annulées, erreurs create/upload, réponses sans `items`, volumes sans défaut/erreur et recherche récursive
  - `file-grid.component.spec.ts` étendu sur rendu template réel, états vide/chargement, CTA, helpers de formatage, icônes, volumes et drag sans `dataTransfer`
  - `file-table.component.spec.ts` étendu sur rendu template réel, états vide/chargement, CTA, helpers de formatage, volumes, checkbox, menu et drag sans `dataTransfer`
  - `drive.component.spec.ts` étendu sur annulations, erreurs, drag/drop, volumes, Google Drive et formats limites
  - `account-section.component.spec.ts`
  - `account-section.component.spec.ts` étendu sur snapshots absents, rôles non-admin, copy sans ID et fermeture de suppression
  - `account-section.component.spec.ts` étendu sur champs `role`/`roles` absents et fermeture des branches restantes
  - `advanced-section.component.spec.ts`
  - `advanced-section.component.spec.ts` étendu sur préférences inchangées, navigation invalide, reset, parsing de rapports, erreurs doctor et cible de scroll absente
  - `appearance-section.component.spec.ts`
  - `google-section.component.spec.ts`
  - `notifications-section.component.spec.ts`
  - `privacy-section.component.spec.ts`
  - `privacy-section.component.spec.ts` étendu sur timers de statut et nom de fichier d'export déterministe
  - `profile-section.component.spec.ts`
  - `google-section.component.spec.ts` étendu sur statut connecté, messages temporisés, erreur de déconnexion et garde du listener OAuth
  - `profile-section.component.spec.ts` étendu sur initiales vides, timers de statut, erreurs avatar non typées et compression à dimensions nulles
  - `security-section.component.spec.ts`
  - `share-panel.component.spec.ts`
  - `share-panel.component.spec.ts` étendu sur les guards sans cible/partage et liens absents
  - `albums.component.spec.ts` étendu sur les flux liste, détail, panneaux, médias, partage et IA
  - `albums.component.spec.ts` finalisé sur initialisation, erreurs de détail, guards sans album actif, toggles UI, URLs candidates, viewer vide et drag/swipe IA
  - `notes-api.service.spec.ts`
  - `notes-api.service.spec.ts` étendu sur les URLs hors proxy local, le fallback sans base, les paramètres vides et les tags sans état
  - `notes-state.service.spec.ts`
  - `notes.component.spec.ts` ajouté sur les flux liste, filtres, brouillons, favoris, archives, corbeille, tags, dossiers, partage et historique
  - `notes.component.spec.ts` étendu sur sélection par route/liste, erreurs éditeur/création, refresh de note sélectionnée, guards sans note sélectionnée et valeurs vides
  - `raw-develop.service.spec.ts`
  - `raw-develop.util.spec.ts`
  - `raw-develop.component.spec.ts`
  - `raw-develop.component.spec.ts` étendu sur export PNG, suppression du dernier preset, fallback thumbnail, remplacement d'URL preview et rendu local sans overlay
  - `raw-develop.component.spec.ts` étendu sur blobs de rendu non exploitables, fallback thumbnail invalide et guards de rendu local/pointeurs sans canvas valide
  - `photos.component.spec.ts` étendu sur dates, volumes, scan, viewer, carte, partage, move, retry média et branches de garde
  - `photos.component.spec.ts` étendu sur groupes disque dupliqués, erreur volumes, branches viewer, RAW en erreur et fallback legacy metadata en échec
  - `photos.component.spec.ts` étendu sur rechargement après scan, viewer RAW avec succès/fallback, erreur générique d'édition metadata, garde de décodage blob et nettoyage de timer thumbnail
  - `photos.component.spec.ts` étendu sur listes API sans `items`, query par `id`, callbacks map, fallbacks move, décodage `createImageBitmap`/`Image`, erreurs média async et nettoyage `ngOnDestroy`
  - `api.service.spec.ts` étendu sur contrats HTTP auth, contacts, files/storage, drive, photos, raw, albums, shares et welcome
  - `api.service.spec.ts` étendu sur contrats HTTP monitoring, weather, vault, calendar, mail, CV et admin
  - `api.service.spec.ts` étendu sur proxy Angular sans `apiUrl`, upload drive, upload photos et téléchargement photo
  - `endpoints.spec.ts` étendu sur tous les builders de routes paramétrés restants
- reste à faire:
  - documenter ou traiter les branches techniques restantes de `api.service.ts` seulement si elles correspondent à un risque réel

### Lot 5 - API modules restants

- Cible:
  - `monitoring`
  - `vaultwarden-bridge`
  - `users`
  - `vault`
- Priorité:
  - comportements conditionnels
  - exceptions métier
  - cas limites
  - dépendances externes mockées proprement
- Livrable:
  - couverture API homogène
  - réduction des gros trous actuels
- statut:
  - terminé sur statements/functions/lines
- réalisé:
  - `users.service.ts` largement couvert
  - `vault.service.ts` couvert à `100%` statements/functions/lines et `98.63%` branches
  - `vaultwarden-bridge.service.ts` largement couvert
  - `monitoring.service.ts` remonté à `95.24%` statements, `76.12%` branches, `98.33%` functions et `100%` lines
  - `security-event.service.ts` largement couvert
  - `ephemeral-state.service.ts` couvert
  - `error-log.service.ts` largement couvert
  - `config.ts` désormais couvert sur le chargement, le parsing et les garde-fous prod
  - `vaultwarden-bridge.service.ts` monté à `99.7%` statements, `80.9%` branches, `97.29%` functions et `100%` lines
  - `vault` au-dessus du seuil `95%` statements/functions/lines
  - `monitoring.service.ts` au-dessus du seuil `95%` statements/functions/lines
- reste à faire:
  - lot 5 considéré terminé pour statements/functions/lines
  - les branches de `monitoring.service.ts` et de quelques helpers `common` restent les reliquats les plus visibles côté API
  - `files.service.ts` et `storage.service.ts` ne sont plus prioritaires
  - traiter ensuite `monitoring.service.ts`, `users.service.ts` ou `config.validation.ts` pour chercher le prochain gain API de branches

### Lot 6 - Front composants complexes

- Cible:
  - composants standalone plus couplés
  - zones UI qui restent sous-couvertes après les services
- Règle:
  - refactorer si nécessaire avant de tester
  - éviter les specs fragiles uniquement orientées DOM
- Livrable:
  - fermeture des trous restants côté front
- statut:
  - démarré
- réalisé:
  - premier passage sur un composant settings plus couplé via `profile-section.component.spec.ts`
  - `login.component.spec.ts` finalisé sur les branches métier principales de connexion et d'inscription
  - `profile-section.component.spec.ts` étendu sur les branches de préparation d'avatar
  - `profile-section.component.spec.ts` et `google-section.component.spec.ts` étendus sur les branches de garde, timers et fallbacks restants
  - `advanced-section.component.spec.ts` étendu sur les branches de garde, parsing et erreurs HTTP restantes
  - `account-section.component.spec.ts` et `privacy-section.component.spec.ts` étendus sur les fallbacks de compte, timers et export de donnees
  - `account-section.component.spec.ts` finalisé sur les branches de rôle utilisateur/admin
  - `share-panel.component.spec.ts` ajouté sur les états de partage, expiration, révocation et réactivation
  - `photos.component.spec.ts` ajouté et étendu sur filtres/groupes, import, scan, viewer, carte, médias, partage, suppression, déplacement, RAW, fallback legacy, édition metadata, fallback de décodage blob, nettoyage de timer thumbnail, callbacks map et nettoyage `ngOnDestroy`
  - `raw-develop.component.spec.ts` étendu sur export PNG, suppression du dernier preset, fallback thumbnail, remplacement d'URL preview et rendu local sans overlay
  - `raw-develop.component.spec.ts` étendu sur les branches d'erreur de blob non rendable et les guards de rendu local/pointeur
  - `settings.service.spec.ts` étendu sur les defaults et les fallbacks storage/document, sans forcer `resetApp` car `window.location.reload` n'est pas espionnable proprement sous Karma/Chrome
  - `settings.service.spec.ts` étendu sur `resetApp` via une option de non-reload pour couvrir la suppression de storage sans recharger Karma/Chrome
  - `albums.component.spec.ts` finalisé sur les branches de garde, toggles, viewer vide, URLs candidates et drag/swipe IA
- reste à faire:
  - poursuivre les composants lourds restants et les reliquats de branches front après le premier passage `features/photos`

### Lot 7 - Finition et seuils

- Relancer les couvertures complètes.
- Lister les fichiers encore sous le seuil.
- Corriger les derniers écarts par petits lots.
- Ajouter les seuils bloquants en CI.
- Livrable:
  - `95%` atteint ou écart résiduel précisément documenté
- statut:
  - en cours
  - seuil bloquant du lanceur local activé en CI via `make test-local-launcher`
  - seuils CI globaux Front/API/Shared restant à confirmer ou à ajouter dans leurs dépôts respectifs

## Prochain lot historique (reporté)

- priorité immédiate:
  - continuer côté front en maintenant `95%` statements/functions/lines
- cible:
  - `GG-Front/src/app/features/photos/raw-develop`
- objectif:
  - maintenir le front au-dessus de `95%` statements
  - conserver le front au-dessus de `95%` lines/functions
  - garder `95%` branches comme cible de finition, sans forcer les branches artificielles
  - garder `GG-Shared` sur une base de tests réelle et exécutable
- validation:
  - `cd GG-Front && npm run test -- --watch=false --browsers=ChromeHeadlessNoSandbox`
  - `cd GG-Front && npm run test:cov -- --watch=false --browsers=ChromeHeadlessNoSandbox`
- sortie attendue:
  - nouveaux specs ciblés
  - couverture front mise à jour
  - commit dédié conforme à la convention

## Front - Détail

- Cartographier les fichiers les moins couverts et les plus stables à tester:
  - `src/app/core/auth`
  - `src/app/core/api`
  - `src/app/core/utils`
  - services purs des features
- Ajouter une vraie cartographie de couverture par dossier:
  - `src/app/core`
  - `src/app/features/auth`
  - `src/app/features/drive`
  - `src/app/features/photos`
  - `src/app/features/albums`
  - `src/app/features/notes`
  - `src/app/features/settings`
- Ajouter des tests en priorité sur:
  - services avec logique métier
  - utilitaires purs
  - guards
  - interceptors
  - composants critiques d'authentification et navigation
- Éviter de viser d'abord les gros composants UI très couplés si des services plus simples peuvent faire monter la couverture plus vite.
- Ajouter des tests de non-régression pour:
  - flux CSRF
  - login / register / refresh / logout
  - gestion d'erreurs
  - feature flags
- Ajouter ensuite des tests ciblés sur:
  - adaptation de payload API
  - comportement des stores
  - gestion des formulaires
  - cas limites des composants standalone critiques
- Réduire ou isoler les composants trop difficiles à tester avant d'empiler des specs fragiles.

## API - Détail

- Extraire la couverture par module et traiter en premier:
  - `vault`
  - `users`
  - `monitoring`
  - `auth`
  - `files`
  - `storage`
- Prioriser les services métier purs avant les zones fortement couplées à l'infra.
- Ajouter des tests sur:
  - branches d'erreur
  - validations
  - permissions
  - comportements conditionnels
  - cas limites et retours anticipés
- Ordre de travail recommandé:
  1. `auth`
  2. `files`
  3. `storage`
  4. `users`
  5. `monitoring`
  6. `vault`
- Pour chaque module:
  - couvrir les helpers purs
  - couvrir le service principal
  - couvrir les filtres/guards/validators associés
  - couvrir les cas négatifs et exceptions métier

## Shared - Détail

- `GG-Shared` entre dans le périmètre du `95%`.
- Mettre en place une vraie suite de tests.
- Cibler en priorité:
  - helpers purs
  - transformations
  - validateurs
  - sérialisation / désérialisation si présents
- Si le package ne contient que des types sans logique exécutable:
  - documenter les limites
  - ne pas gonfler artificiellement la couverture
  - supprimer ou isoler le code non testable si nécessaire

## Validation

- Front:
  - `npm run test -- --watch=false --browsers=ChromeHeadlessNoSandbox`
  - `npm run test:cov -- --watch=false --browsers=ChromeHeadlessNoSandbox`
- API:
  - `npm run test`
  - `npm run test:cov`
- Shared:
  - `npm test`

## Rappel commits

- utiliser des commits ciblés par lot
- respecter Conventional Commits
- exemples:
  - `test(front): cover core api services`
  - `test(api): cover files and storage services`
  - `docs(repo): refresh coverage roadmap`
  - `npm run test:cov`
- Shared:
  - définir une vraie commande de test avant de parler de couverture

## Ordre recommandé pour la reprise du développement

1. Lot 0 - Base de référence
2. Lot 1 - Front `core`
3. Lot 2 - API `auth + files + storage`
4. Lot 3 - Shared
5. Lot 4 - Front `features` à fort rendement
6. Lot 5 - API modules restants
7. Lot 6 - Front composants complexes
8. Lot 7 - Finition et seuils

## Règles d'exécution

1. Travailler par petits lots de fichiers.
2. Écrire les tests avant ou pendant le correctif de structure.
3. Relancer la couverture après chaque lot.
4. Corriger immédiatement toute instabilité.
5. Ne pas masquer une architecture difficile à tester par des mocks excessifs.
6. Refactorer si le code est trop couplé pour être testé proprement.
7. Mettre en place un seuil CI seulement quand les suites deviennent fiables.

## Risques

- `95%` sur `front + api` demandera un travail important, pas une simple passe de correction.
- Un objectif global sans périmètre clair peut mener à beaucoup de tests fragiles ou peu utiles.
- Viser les composants UI complexes trop tôt ralentira fortement la progression.

## Suites optionnelles de couverture

- aucun lot obligatoire restant sur `front` ou `api` pour l'objectif `95%`
- conserver seulement des reprises optionnelles:
  - durcir quelques branches défensives résiduelles si elles ont une vraie valeur métier
  - élargir `shared` uniquement si du runtime exécutable supplémentaire apparaît
