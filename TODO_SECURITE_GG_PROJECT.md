# TODO sécurité — GG-project / personal-cloud-api

## Priorité immédiate — suite audit/pentest du 2026-07-12

Ce bloc passe avant les anciennes phases tant que le rapport [docs/security/SECURITY_AUDIT_20260712.md](/home/gboileau/GG-Project/docs/security/SECURITY_AUDIT_20260712.md) et le rapport [docs/security/pentest-final-report.md](/home/gboileau/GG-Project/docs/security/pentest-final-report.md) ne sont pas revenus à un état acceptable.

Constat du `2026-07-12` :

- [x] `make env-audit` : `PASS`
- [x] `DRY_RUN=1 make runtime-secrets-rotate` : dry-run genere
- [x] `make network-exposure-check` : `PASS`
- [x] `make security-audit` sans stack active : aucun conteneur `gg-project` actif
- [x] `make domain-dns-check` en local : `WARN` non bloquant
- [x] `INFRA_ENV_FILE=personal-cloud-infra/.env.prod make domain-dns-check` : `FAIL` sur `api.gg-project.fr`
- [x] `make pentest-final` : `FAIL`

Etat reel a traiter :

- `gg-project.fr` resout
- `www.gg-project.fr` resout
- `api.gg-project.fr` ne resout pas en verification prod
- audit dependances backend : `9 high`, `15 moderate`
- audit dependances front : `9 high`
- DAST : `PASS` sur stack active (`10/10`), avec ancien faux blocage de reporting corrige
- rotation locale prete, mais rotation externe restante encore hors repo

Travail demande maintenant, dans cet ordre :

- [ ] Corriger le DNS de `api.gg-project.fr` puis rejouer le check DNS prod.
- [x] Démarrer la stack `gg-project` cible puis rejouer `make security-audit`.
- [x] Rejouer `make pentest-final` avec stack active et rapport DAST réel.
- [ ] Traiter le lot de dépendances vulnérables backend révélé par `npm audit`.
- [ ] Traiter le lot de dépendances vulnérables front révélé par `npm audit`.
- [ ] Exécuter la rotation réelle des secrets externes encore à confirmer hors repo : révocation du token GitHub historique, régénération du `GOOGLE_CLIENT_SECRET`, puis redémarrage et revalidation.

Critère de sortie :

- `make domain-dns-check` non bloquant en local et vert en mode prod ;
- `make security-audit` exécuté avec conteneurs actifs ;
- `make pentest-final` exécuté avec une vraie cible DAST, sans faux négatif de reporting, et avec un nombre de vulnérabilités résiduelles explicitement justifié ;
- les actions hors repo sont tracées dans `docs/security/EXPOSED_SECRETS_ROTATION_CHECKLIST.md`.

Dernier resultat observe avec stack active le `2026-07-12` :

- `make security-audit` : `PASS`
- `make network-exposure-check` : `PASS`
- `make domain-dns-check` local : `WARN` non bloquant
- `make domain-dns-check` prod : `FAIL` sur `api.gg-project.fr`
- `make pentest-final` : `FAIL`
- `DAST` : `PASS` (`10/10`)
- blocage principal restant : `npm audit` backend/front

## Objectif

Renforcer la sécurité réelle de `GG-Project`, en priorité sur les zones liées à l'authentification, aux autorisations, aux fichiers utilisateur, aux secrets, aux intégrations externes et à l'exposition réseau.

Ce TODO est destiné à être donné à Codex comme feuille de route. Codex doit avancer par petits lots, produire des tests utiles, ne pas modifier l'architecture sans justification, et toujours expliquer les risques couverts.

Le but n'est pas seulement d'augmenter la couverture Jest. Le but est de verrouiller les zones où une régression peut provoquer une fuite de données, une perte de fichiers, un accès non autorisé, une exposition de secret ou une mauvaise exposition réseau.

---

## État actuel

Il n'y a pas de vrai `TODO` / `FIXME` dans les tests du `personal-cloud-api`.

Aucun test désactivé n'a été identifié :

- pas de `it.skip` ;
- pas de `describe.skip` ;
- pas de `test.skip` ;
- pas de `test.todo`.

La suite actuelle est saine :

- `15` suites ;
- `85` tests ;
- tout passe avec :

```bash
npm test -- --runInBand
```

Le fichier ouvert actuellement est déjà couvert et vert :

```text
/home/gboileau/GG-Project/personal-cloud-api/src/common/current-user.decorator.spec.ts
```

### État réel observé au 2026-07-09

Cet état remplace les chiffres historiques ci-dessus quand il faut décider du prochain lot.

- Suite backend réellement verte : `37` suites, `379` tests, via `cd personal-cloud-api && npm test -- --runInBand`.
- `jest.config.js` contient maintenant un `collectCoverageFrom` progressif centré sur les fichiers exécutables critiques.
- Le backlog sécurité n'est donc pas vide, mais il est désormais plus avancé que le texte historique du TODO.

Statut synthétique par bloc :

| Bloc | Statut observé | Commentaire court |
|---|---|---|
| Bloc 1 — Fichiers / path traversal / isolation utilisateur | `avance` | `files`, `storage`, `shares` et `drive` sont testes sur plusieurs garde-fous critiques. `storage-path.ts` refuse maintenant explicitement les sorties de volume sur `../` et chemins absolus, avec regression tests sur les endpoints de partage public, et la regle est documentee dans `docs/security/STORAGE_PATH_RESOLUTION.md`. |
| Bloc 2 — Securite / auth / acces | `avance` | `auth.service`, `auth.controller`, `users.service`, la config prod, `security.middleware.ts`, `admin.guard.ts`, `jwt.strategy.ts`, `refresh.strategy.ts`, `jwt-auth.guard.ts`, `refresh-auth.guard.ts` et `admin.controller.ts` sont testes. Le bypass MFA admin via `register()` est corrige et couvert par regression test; le reste releve surtout d'un approfondissement de couverture fonctionnelle. |
| Bloc 3 — Services sensibles | `avance` | `vault.service.ts`, `vaultwarden-bridge.service.ts`, `public-contact.service.ts` et `mail/google.service.ts` sont couverts, y compris sur plusieurs cas de redaction d'erreurs/logs sensibles. Le reste releve surtout d'un durcissement complementaire si de nouveaux connecteurs apparaissent. |
| Bloc 4 — Uploads dangereux | `partiel avance` | Les tests couvrent deja noms invalides, MIME, ZIP vides ou surdimensionnes, archives invalides et plusieurs erreurs de destination. Il manque encore une validation explicite du lot contre toutes les cibles upload annexes. |
| Bloc 5 — Exposition reseau / prod | `avance` | La config prod et Traefik ont ete verifies, `env_audit`, `network_exposure_check` et `security_audit` passent, et la synthese est documentee dans `docs/security/NETWORK_PROD_VERIFICATION.md`. Mailu, Dozzle et maintenant Vaultwarden sont explicites via des profils/commandes dedies en production. Les variantes archivees `docker-compose-backup/*` ont aussi ete durcies pour eviter `network_mode: host`, sockets Docker en ecriture et expositions inutiles. |
| Bloc 6 — Backup / restore | `partiel avance` | `make backup-create` et `make backup-restore-test` ont ete valides en runtime le `2026-07-09` avec dump Mongo, archives `storage_*`, archive `vaultwarden_data`, checksums et restauration Mongo dans une base temporaire supprimee ensuite. Il reste a valider une restauration volume sur emplacement separe. |
| Bloc 7 — Couverture globale | `partiel avance` | `collectCoverageFrom` progressif est actif sur les fichiers executables critiques. Le rapport met maintenant en evidence les zones encore a `0%`, notamment `calendar`, `contacts`, `cv`, `settings`, `weather`, `welcome` et plusieurs controllers non testes. |

Conclusion operationnelle :

- Le prochain travail ne doit pas repartir de zero.
- La rotation locale des secrets runtime est maintenant automatisable via `make runtime-secrets-rotate`.
- Prochaine cible la plus rentable : terminer la rotation manuelle restante hors repo, surtout la revocation du token GitHub expose et la regeneration du `GOOGLE_CLIENT_SECRET`, puis redemarrer les services concernes.

---

## Problème principal

Le backlog de tests n'est pas écrit sous forme de commentaires dans le code. Il se trouve surtout dans les zones importantes qui n'ont pas encore de fichier `*.spec.ts` adjacent.

En regardant les fichiers importants de type :

- `service` ;
- `controller` ;
- `guard` ;
- `middleware` ;
- `util` ;
- autres fichiers sensibles ;

on compte environ `110` fichiers, dont seulement `10` ont un fichier de test adjacent.

Les domaines les moins couverts en volume sont :

| Domaine | Nombre estimé de fichiers sans spec |
|---|---:|
| `mail` | 17 |
| `notes` | 12 |
| `settings` | 7 |
| `common` | 7 |
| `admin` | 7 |
| `photos` | 7 |

Point important : la couverture actuelle n'est pas globale, car :

```text
/home/gboileau/GG-Project/personal-cloud-api/jest.config.js
```

ne contenait pas encore de `collectCoverageFrom` dans son etat historique.

Donc le rapport de couverture historique montrait principalement les fichiers déjà touchés par les tests existants, pas toute la surface réelle du backend. Ce point est en cours de correction via le `collectCoverageFrom` progressif deja ajoute.

---

## Priorité générale

Ne pas commencer par les fonctionnalités simples.

Commencer par les zones qui peuvent provoquer :

- une fuite de données personnelles ;
- un accès non autorisé ;
- une élévation de privilège ;
- une exposition de secrets ;
- une erreur serveur exploitable ;
- une régression sur l'authentification ;
- une lecture, suppression ou modification de fichiers hors périmètre ;
- une perte de données lors d'un backup / restore.

Ordre recommandé :

1. Fichiers / stockage / path traversal / isolation utilisateur ;
2. Secrets / environnement / garde-fous production ;
3. Authentification / sessions / refresh / cookies / CSRF ;
4. Autorisations / admin / rôles ;
5. Services sensibles : vault, mail, Google, public contact ;
6. Uploads dangereux ;
7. Exposition réseau : Traefik, ports, Swagger, HTTPS ;
8. Backup / restore non destructif ;
9. Amélioration progressive de la couverture Jest.

---

## Sécurité applicative complète

Cette section complète le backlog initial orienté tests API. Elle fixe les phases des prochaines sessions de travail.

### Phase 0 — Cartographie de sécurité

Objectif : savoir précisément où sont les risques avant de coder.

Tâches :

- [x] Lister les routes API exposées.
- [x] Lister les controllers publics et privés.
- [x] Lister les guards et stratégies auth.
- [x] Lister les services qui manipulent des fichiers.
- [x] Lister les services qui manipulent des secrets, tokens ou données personnelles.
- [x] Lister les fichiers de configuration env / prod / Docker / Traefik.
- [x] Identifier les routes admin.
- [x] Identifier les routes accessibles sans authentification.
- [x] Identifier les services optionnels exposables : Google, Vaultwarden, Mailu, Photo AI, monitoring.

Livrable :

- une liste courte des zones critiques ;
- les fichiers à tester en premier ;
- les commandes de validation disponibles.

Livrable courant :

- [docs/security/PHASE0_SECURITY_CARTOGRAPHY.md](/home/gboileau/GG-Project/docs/security/PHASE0_SECURITY_CARTOGRAPHY.md)

Critère de sortie :

- la session suivante peut commencer sans chercher quoi tester.

---

### Phase 1 — Fichiers / NAS / path traversal

Objectif : empêcher tout accès hors racine et toute fuite entre utilisateurs.

Risques couverts :

- lecture hors dossier autorisé ;
- écriture hors dossier autorisé ;
- suppression hors dossier autorisé ;
- accès croisé entre utilisateurs ;
- chemins `../` ;
- chemins absolus ;
- noms de fichiers ambigus ;
- symlinks dangereux si le code les suit.

Tâches :

- [x] Lire les services fichiers / storage / drive / shares.
- [x] Identifier la fonction qui résout les chemins disque.
- [x] Ajouter tests sur refus de `../`.
- [x] Ajouter tests sur refus de chemin absolu.
- [x] Ajouter tests sur tentative de sortir de la racine utilisateur.
- [x] Ajouter tests sur isolation entre deux utilisateurs.
- [x] Ajouter tests sur download hors périmètre.
- [x] Ajouter tests sur rename / move hors périmètre.
- [x] Ajouter tests sur suppression hors périmètre.
- [x] Documenter la règle de résolution de chemin.

Fichiers probables :

```text
personal-cloud-api/src/files/*
personal-cloud-api/src/storage/*
personal-cloud-api/src/drive/*
personal-cloud-api/src/shares/*
```

Validation :

```bash
cd personal-cloud-api
npm test -- --runInBand
```

Critère de sortie :

- les opérations fichier critiques rejettent `../`, chemins absolus et accès croisés ;
- la suite complète passe.

---

### Phase 2 — Secrets / env / garde-fous production

Objectif : empêcher une configuration faible ou dangereuse en production.

Risques couverts :

- secrets faibles ;
- secrets manquants ;
- tokens ou clés dans le dépôt ;
- confusion local / prod ;
- `FORCE_HTTPS` absent en production ;
- Swagger exposé en production ;
- CORS trop permissif.

Tâches :

- [x] Lire la config API.
- [x] Lire les scripts `env-audit` / `security-audit` s'ils existent.
- [x] Vérifier que les secrets critiques sont obligatoires en prod.
- [x] Vérifier que les secrets critiques ont une longueur minimale.
- [x] Vérifier que `FORCE_HTTPS=true` est obligatoire en prod.
- [x] Vérifier que Swagger n'est pas exposé en prod par défaut.
- [x] Vérifier que CORS est strict en prod.
- [x] Ajouter tests ou checks de config prod faible.
- [x] Scanner le repo pour `.env`, tokens, clés privées, secrets Google, JWT, refresh tokens.
- [x] Tourner localement les secrets runtime internes lorsque la rotation est faisable sans dependance fournisseur externe.

Fichiers probables :

```text
personal-cloud-api/src/config*
personal-cloud-api/src/main.ts
personal-cloud-api/.env.example
scripts/**
Makefile
```

Validation :

```bash
make env-audit
make security-audit
cd personal-cloud-api && npm test -- --runInBand
```

Critère de sortie :

- une config prod faible échoue explicitement ;
- aucun secret réel n'est présent dans le dépôt ;
- les audits donnent des messages actionnables.

---

### Phase 3 — Auth / refresh / cookies / CSRF

Objectif : verrouiller l'authentification et les sessions.

Risques couverts :

- refresh token réutilisable après logout ;
- session trop longue ;
- cookie non `httpOnly` ;
- cookie non `secure` en prod ;
- CSRF si cookies utilisés ;
- accès avec token expiré ;
- erreur auth qui fuit trop d'information.

Tâches :

- [x] Lire auth service / controller / guards / strategies.
- [x] Vérifier login / register / refresh / logout.
- [x] Tester token expiré.
- [x] Tester refresh invalide.
- [x] Tester logout puis refresh.
- [x] Tester utilisateur supprimé ou désactivé si applicable.
- [x] Tester cookie flags si l'API utilise des cookies.
- [x] Tester CSRF si la protection existe.
- [x] Vérifier que les erreurs auth ne donnent pas d'information excessive.

Fichiers probables :

```text
personal-cloud-api/src/auth/*
personal-cloud-api/src/common/*guard*
personal-cloud-api/src/common/*strategy*
personal-cloud-front/src/app/core/auth/*
```

Validation :

```bash
cd personal-cloud-api
npm test -- --runInBand
```

Critère de sortie :

- login / refresh / logout ont des tests sécurité ;
- les cas invalides sont couverts ;
- la suite complète passe.

---

### Phase 4 — Autorisations / admin / rôles

Objectif : empêcher l'élévation de privilège et l'accès admin non autorisé.

Risques couverts :

- route admin accessible sans auth ;
- route admin accessible à un utilisateur normal ;
- action destructive accessible sans rôle admin ;
- auto-promotion utilisateur ;
- modification de rôle non contrôlée ;
- fuite d'informations admin.

Tâches :

- [x] Lire `admin.controller.ts`.
- [x] Lire les guards admin.
- [x] Tester non authentifié refusé.
- [x] Tester authentifié non admin refusé.
- [x] Tester admin autorisé.
- [x] Vérifier les actions destructrices.
- [x] Vérifier les réponses en cas d'erreur service.
- [x] Vérifier que les routes admin ne renvoient pas de secrets.

Fichiers probables :

```text
personal-cloud-api/src/admin/*
personal-cloud-api/src/users/*
personal-cloud-api/src/auth/*guard*
```

Validation :

```bash
cd personal-cloud-api
npm test -- --runInBand
```

---

### Phase 5 — Services sensibles : Vault / Google / Mail / Public contact

Objectif : empêcher la fuite de secrets, tokens et données personnelles.

Risques couverts :

- token Google dans une erreur ;
- contenu email dans un log ;
- secret vault dans une erreur ;
- accès vault croisé entre utilisateurs ;
- appel réseau réel dans un test ;
- dépendance externe indisponible qui casse l'API ;
- public contact utilisé comme canal d'abus.

Tâches :

- [x] Tester `vault.service.ts`.
- [x] Tester `vaultwarden-bridge.service.ts`.
- [x] Tester `mail/google.service.ts`.
- [x] Tester `public-contact.service.ts`.
- [x] Vérifier absence de token / secret / payload sensible dans erreurs et logs.
- [x] Mock complet des dépendances externes.
- [x] Tester timeouts / réponses invalides si mockable.
- [x] Tester accès croisés entre utilisateurs.

Validation :

```bash
cd personal-cloud-api
npm test -- --runInBand
```

---

### Phase 6 — Uploads dangereux

Objectif : éviter l'écriture dangereuse ou l'abus de stockage.

Risques couverts :

- upload trop gros ;
- double extension ;
- MIME inattendu ;
- nom de fichier dangereux ;
- fichier vide ;
- archive piégée ;
- écriture hors dossier ;
- exécution indirecte d'un fichier uploadé.

Tâches :

- [x] Lire upload controller / service.
- [x] Identifier limite de taille.
- [x] Identifier validation MIME si présente.
- [x] Tester nom de fichier avec `../`.
- [x] Tester nom de fichier absolu.
- [x] Tester double extension.
- [x] Tester fichier vide.
- [x] Tester fichier au-dessus de la limite si possible.
- [x] Vérifier que l'upload ne contourne pas l'isolation utilisateur.

Validation :

```bash
cd personal-cloud-api
npm test -- --runInBand
```

---

### Phase 7 — Exposition réseau / Traefik / prod

Objectif : empêcher une exposition publique accidentelle.

Risques couverts :

- dashboard Traefik public ;
- Swagger public en prod ;
- ports inutiles exposés ;
- services optionnels exposés par défaut ;
- `photo-ai`, Vaultwarden ou Mailu bloquants ou exposés sans activation explicite ;
- CORS trop large ;
- absence de HTTPS forcé.

Tâches :

- [x] Lire les fichiers Compose.
- [x] Lire la config Traefik.
- [x] Lister les ports exposés.
- [x] Vérifier que le core démarre sans modules optionnels.
- [x] Vérifier que les modules optionnels sont activables explicitement.
- [x] Vérifier dashboard Traefik non public sans protection.
- [x] Vérifier Swagger désactivé en prod.
- [x] Vérifier `FORCE_HTTPS=true` en prod.

Fichiers probables :

```text
personal-cloud-infra/**
docker-compose*.yml
traefik/**
Makefile
scripts/docker/**
```

Validation :

```bash
make doctor
make security-audit
make env-audit
```

---

### Phase 8 — Backup / restore non destructif

Objectif : protéger les données avant toute opération de maintenance.

Risques couverts :

- restauration destructive ;
- perte Mongo ;
- perte fichiers ;
- backup incomplet ;
- volume écrasé ;
- restauration non testée.

Tâches :

- [x] Documenter ce qui est sauvegardé.
- [x] Documenter ce qui n'est pas sauvegardé.
- [x] Tester sauvegarde Mongo.
- [x] Tester sauvegarde fichiers.
- [x] Tester sauvegarde Vaultwarden si module activé.
- [x] Tester restauration dans un volume séparé.
- [x] Interdire toute restauration destructive sans confirmation explicite.
- [x] Ajouter une commande `backup-restore-test` si absente.

Validation :

```bash
make backup-create
make backup-restore-test
```

Critère de sortie :

- une restauration peut être testée sans écraser les données existantes.

---

## Sessions de travail préparées

### Session 1 — Cartographie + fichiers/path traversal

Objectif : cartographier les services fichiers et commencer par le risque le plus important pour un cloud personnel.

Tâches Codex :

1. Lire `AGENT.md`, ce fichier, puis les services `files`, `storage`, `drive` et `shares`.
2. Identifier où les chemins sont résolus.
3. Lister les risques exacts : `../`, chemin absolu, accès croisé utilisateur, suppression hors racine.
4. Ajouter les premiers tests sur la fonction ou le service le plus central.
5. Lancer la suite API complète.

Prompt direct :

```text
Tu travailles sur GG-Project, dans personal-cloud-api.
Lis AGENT.md puis TODO_SECURITE_GG_PROJECT.md.

Session 1 : sécurité fichiers / path traversal.

Objectif : empêcher toute lecture, écriture, suppression ou déplacement hors racine utilisateur.

Commence par lire les services files/storage/drive/shares et identifie le point central de résolution de chemin.
Avant de coder, réponds avec :
1. les fichiers lus ;
2. la fonction ou classe qui résout les chemins ;
3. les risques sécurité ;
4. les tests que tu vas ajouter ;
5. les fichiers que tu vas modifier.

Tests attendus :
- refus de ../ ;
- refus de chemin absolu ;
- refus d'accès croisé entre utilisateurs ;
- refus de move/rename hors racine ;
- refus de delete hors racine si le service le permet.

Ne fais aucun reset, aucune suppression de données, aucun appel réseau réel.
Lance ensuite : cd personal-cloud-api && npm test -- --runInBand.
```

Critère de sortie : suite API complète verte et tests sécurité ajoutés sur un flux fichier central.

---

### Session 2 — Secrets / env / prod guard

Objectif : empêcher une configuration dangereuse en production.

Prompt direct :

```text
Tu travailles sur GG-Project.
Session 2 : secrets / env / garde-fous production.

Lis la config API, les scripts env-audit/security-audit, Makefile et les fichiers .env.example.
Objectif : vérifier qu'une configuration prod faible échoue explicitement.

À couvrir :
- secrets JWT/session/refresh absents ou trop courts ;
- FORCE_HTTPS obligatoire en prod ;
- Swagger désactivé en prod ;
- CORS strict en prod ;
- absence de secrets réels dans les fichiers suivis.

Avant de coder, donne les risques, les fichiers ciblés et les tests/checks prévus.
Après modification, lance les tests pertinents et indique ce qui n'a pas pu être validé.
```

---

### Session 3 — Auth / refresh / logout / CSRF

Objectif : verrouiller les flux auth.

Prompt direct :

```text
Tu travailles dans personal-cloud-api.
Session 3 : auth / refresh / logout / cookies / CSRF.

Lis auth.service, auth.controller, guards et stratégies.
Ajoute ou complète les tests pour :
- login nominal ;
- token expiré ;
- refresh invalide ;
- logout puis tentative de refresh ;
- utilisateur non trouvé ;
- cookie flags si cookies utilisés ;
- CSRF si protection présente.

Ne change pas l'architecture sauf nécessité claire.
Lance npm test -- --runInBand.
```

---

### Session 4 — Admin / rôles / permissions

Objectif : empêcher l'accès admin non autorisé.

Prompt direct :

```text
Tu travailles dans personal-cloud-api.
Session 4 : admin / rôles / permissions.

Lis admin.controller, users.service et les guards de rôle.
Ajoute des tests pour :
- utilisateur non authentifié refusé ;
- utilisateur non admin refusé ;
- admin autorisé ;
- action destructive protégée ;
- absence de fuite de secrets dans les réponses d'erreur.

Lance la suite API complète.
```

---

### Session 5 — Vault / Google / Mail / logs sensibles

Objectif : empêcher la fuite de secrets et tokens.

Prompt direct :

```text
Tu travailles dans personal-cloud-api.
Session 5 : services sensibles Vault / Google / Mail.

Lis vault.service, vaultwarden-bridge.service, mail/google.service et public-contact.service.
Ajoute ou complète les tests pour :
- token absent/invalide ;
- erreur API externe mockée ;
- aucune fuite de token dans les erreurs ;
- aucun contenu email sensible dans les logs ;
- accès vault limité à l'utilisateur ;
- dépendance externe indisponible.

Aucun appel réseau réel. Mocks obligatoires. Suite complète obligatoire.
```

---

### Session 6 — Uploads dangereux

Objectif : limiter les risques d'abus et d'écriture dangereuse.

Prompt direct :

```text
Tu travailles dans personal-cloud-api.
Session 6 : upload sécurisé.

Lis les controllers/services d'upload.
Ajoute des tests pour :
- nom avec ../ ;
- chemin absolu ;
- double extension ;
- fichier vide ;
- dépassement de taille si le code le permet ;
- MIME interdit si restriction présente ;
- isolation utilisateur.

Ne change pas la politique produit sans validation ; teste d'abord le comportement existant.
```

---

### Session 7 — Traefik / exposition réseau / modules optionnels

Objectif : éviter l'exposition accidentelle en prod.

Prompt direct :

```text
Tu travailles sur l'infra GG-Project.
Session 7 : exposition réseau / Traefik / modules optionnels.

Lis docker-compose, personal-cloud-infra, traefik et Makefile.
Vérifie :
- ports exposés ;
- Swagger non public en prod ;
- dashboard Traefik non public sans protection ;
- modules optionnels non lancés par défaut ;
- core lançable sans Vaultwarden/Mailu/Google/Photo-AI ;
- FORCE_HTTPS en prod.

Ne lance pas de commande destructive. Propose les changements minimaux.
```

---

### Session 8 — Backup / restore testable

Objectif : empêcher la perte de données.

Prompt direct :

```text
Tu travailles sur GG-Project.
Session 8 : backup / restore non destructif.

Lis les scripts backup/restore, Makefile et docs.
Objectif : documenter et tester une restauration dans un volume séparé, jamais sur les données existantes.

À vérifier :
- Mongo sauvegardé ;
- fichiers utilisateur sauvegardés ;
- Vaultwarden sauvegardé si activé ;
- restauration test dans volume séparé ;
- confirmation explicite avant toute action destructive.

Interdit : reset DB, suppression volume, prune destructif, restauration écrasante sans accord.
```

---

## Shortlist historique des 5 fichiers à tester en premier

Cette shortlist reste utile, mais elle passe après la phase fichiers/path traversal si le service fichier central n'est pas encore verrouillé.

### 1. `security.middleware.ts`

```text
/home/gboileau/GG-Project/personal-cloud-api/src/common/security.middleware.ts
```

Priorité maximale pour les headers et protections HTTP.

Tests attendus :

- applique les headers de sécurité attendus ;
- ne bloque pas une requête normale ;
- appelle bien `next()` ;
- gère proprement les cas où `req`, `res` ou certaines propriétés sont minimales / mockées ;
- ne loggue pas de données sensibles ;
- ne dépend pas d'un état global fragile.

### 2. `users.service.ts`

Objectif : protéger la gestion des utilisateurs.

Tests attendus :

- création / recherche utilisateur nominale ;
- cas utilisateur introuvable ;
- email invalide ou absent si applicable ;
- protection contre retour excessif de données sensibles ;
- absence de fuite de hash, token ou secret ;
- erreurs repository / base de données correctement gérées ;
- comportement clair si doublon utilisateur.

### 3. `admin.controller.ts`

Objectif : vérifier que les actions admin ne sont pas exposées à des utilisateurs non autorisés.

Tests attendus :

- utilisateur non authentifié refusé ;
- utilisateur authentifié mais non admin refusé ;
- utilisateur admin autorisé ;
- vérification des guards / décorateurs utilisés ;
- pas d'action destructive accessible sans rôle admin ;
- réponse propre en cas d'erreur de service.

### 4. `vault.service.ts`

Objectif : sécuriser le service le plus sensible côté secrets / coffre.

Tests attendus :

- accès filtré par utilisateur ;
- impossible de lire les données vault d'un autre utilisateur ;
- impossible de modifier / supprimer une ressource d'un autre utilisateur ;
- pas de secret exposé dans les erreurs ;
- pas de log de payload sensible ;
- comportement propre si dépendance externe indisponible ;
- cas vide / null / identifiant invalide.

### 5. `mail/google.service.ts`

Objectif : sécuriser l'intégration Google / mail, qui peut exposer tokens, emails et données personnelles.

Tests attendus :

- token absent ou invalide ;
- erreur API Google ;
- timeout ou réponse incomplète si mockable ;
- absence de fuite de token dans les erreurs ;
- absence de log de contenu email sensible ;
- gestion des scopes / autorisations si le code les manipule ;
- comportement propre sur données Google inattendues.

---

## Deuxième vague de fichiers importants

La vague applicative la plus prioritaire est maintenant couverte sur `notes.service.ts` et `photos.service.ts`.

La prochaine vague utile n'est plus un service applicatif unique, mais un lot de consolidation :

1. verifier formellement le lot exposition reseau / prod ;
2. elargir ensuite la couverture sur les zones encore a `0%`.

---

## Règles obligatoires pour Codex

### Avant toute modification

Codex doit toujours commencer par :

1. lire le fichier ciblé ;
2. lire les tests existants adjacents ou similaires ;
3. identifier les dépendances à mocker ;
4. lister les risques sécurité du fichier ;
5. proposer les cas de test ;
6. ne modifier que les fichiers nécessaires.

### Pendant l'écriture des tests

Codex doit respecter ces règles :

- ne pas supprimer de tests existants ;
- ne pas désactiver de tests ;
- ne pas utiliser `it.skip`, `describe.skip`, `test.skip` ou `test.todo` ;
- ne pas rendre les assertions trop faibles ;
- ne pas tester uniquement le happy path ;
- mocker proprement les dépendances externes ;
- éviter les tests dépendants de l'ordre d'exécution ;
- éviter les appels réseau réels ;
- éviter les accès réels à des services externes ;
- conserver des tests lisibles et maintenables ;
- ne pas faire de reset DB ;
- ne pas supprimer de volume ;
- ne pas lancer de commande destructive ;
- ne pas modifier l'exposition réseau sans justification.

### Après modification

Codex doit fournir :

1. résumé des fichiers modifiés ;
2. risques sécurité couverts ;
3. tests ajoutés ;
4. commande de test lancée ;
5. résultat exact de la commande ;
6. risques restants ou points non traités.

---

## Commandes de validation

Commande minimum à lancer après chaque ajout de tests API :

```bash
cd personal-cloud-api
npm test -- --runInBand
```

Si un seul fichier de test est ajouté, lancer aussi un test ciblé quand possible, par exemple :

```bash
cd personal-cloud-api
npm test -- security.middleware.spec.ts --runInBand
```

ou :

```bash
cd personal-cloud-api
npm test -- users.service.spec.ts --runInBand
```

Pour les audits repo / infra :

```bash
make doctor
make env-audit
make security-audit
```

Pour backup / restore :

```bash
make backup-create
make backup-restore-test
```

Ne pas considérer le travail comme terminé si la suite complète pertinente ne passe pas.

---

## TODO détaillé pour Codex

### Bloc 1 — Fichiers / path traversal / isolation utilisateur

- [x] Identifier le service central de résolution de chemin.
- [x] Ajouter ou compléter les tests de `src/shares/shares.service.ts`.
- [x] Ajouter ou compléter les tests de `src/drive/drive.service.ts`.
- [x] Ajouter des tests sur refus de `../`.
- [x] Ajouter des tests sur refus de chemins absolus.
- [x] Ajouter des tests sur refus de sortie de racine utilisateur.
- [x] Ajouter des tests sur accès croisé entre utilisateurs.
- [x] Ajouter des tests sur rename / move hors périmètre.
- [x] Ajouter des tests sur delete hors périmètre.
- [x] Ajouter des tests sur download hors périmètre.

### Bloc 2 — Sécurité / auth / accès

- [x] Ajouter ou compléter les tests de `src/common/security.middleware.ts`.
- [x] Identifier les guards / strategies auth non testés.
- [x] Ajouter les tests manquants sur les guards critiques.
- [x] Ajouter ou compléter les tests de `src/users/users.service.ts`.
- [x] Ajouter ou compléter les tests de `src/admin/admin.controller.ts`.
- [x] Vérifier que les tests couvrent utilisateur non connecté, utilisateur non autorisé et utilisateur autorisé.

### Bloc 3 — Services sensibles

- [x] Ajouter ou compléter les tests de `src/vault/vault.service.ts`.
- [x] Ajouter ou compléter les tests de `src/vault/vaultwarden-bridge.service.ts`.
- [x] Ajouter ou compléter les tests de `src/mail/google.service.ts`.
- [x] Ajouter ou compléter les tests de `src/public-contact/public-contact.service.ts`.
- [x] Vérifier qu'aucun secret, token ou contenu sensible ne peut apparaître dans les erreurs ou les logs.

### Bloc 4 — Uploads dangereux

- [x] Identifier les contrôleurs / services d'upload.
- [x] Tester noms dangereux.
- [x] Tester chemins dangereux.
- [x] Tester taille maximale.
- [x] Tester MIME si restriction présente.
- [x] Tester isolation utilisateur.

### Bloc 5 — Exposition réseau / prod

- [x] Vérifier `FORCE_HTTPS=true` en prod.
- [x] Vérifier Swagger non exposé en prod.
- [x] Vérifier CORS stricte en prod.
- [x] Vérifier rate-limit.
- [x] Vérifier Traefik dashboard non public.
- [x] Vérifier ports exposés.
- [x] Vérifier `security_audit.sh` avec accès Docker.
- [x] Vérifier modules optionnels non lancés par défaut.

### Bloc 6 — Backup / restore

- [x] Documenter ce qui est sauvegardé.
- [x] Documenter ce qui n'est pas sauvegardé.
- [x] Tester sauvegarde Mongo.
- [x] Tester sauvegarde fichiers.
- [x] Tester sauvegarde Vaultwarden si module activé.
- [x] Tester restauration dans un volume séparé.
- [x] Interdire toute restauration destructive sans confirmation explicite.

### Bloc 7 — Couverture globale

- [x] Étudier l'ajout de `collectCoverageFrom` dans `jest.config.js`.
- [x] Ne pas l'ajouter brutalement si cela rend le rapport inutilisable immédiatement.
- [x] Proposer une configuration progressive.
- [x] Identifier les fichiers critiques toujours à zéro couverture.
- [x] Créer une liste priorisée des prochains fichiers à tester.

Shortlist issue du premier rapport coverage progressif :

1. `src/admin/admin-storage-redundancy.service.ts`
2. `src/calendar/calendar.service.ts`
3. `src/contacts/google-contacts.service.ts`
4. `src/mail/gmail.service.ts`
5. `src/settings/security.service.ts`

---

## Critères d'acceptation

Un bloc est considéré comme terminé seulement si :

- les tests existent ;
- les tests passent ;
- les cas d'échec sont couverts ;
- les cas non autorisés sont couverts quand applicable ;
- les mocks sont propres ;
- aucune donnée sensible n'est logguée dans les tests ;
- aucune dépendance externe réelle n'est appelée ;
- aucun secret réel n'est ajouté ;
- aucun changement destructif n'est introduit ;
- la suite complète pertinente passe.

---

## Note importante

Le but n'est pas de gonfler artificiellement la couverture.

Le but est de sécuriser l'application complète : fichiers, auth, accès, données personnelles, secrets, intégrations externes, coffre, mail, partage, stockage, exposition réseau et sauvegarde.
