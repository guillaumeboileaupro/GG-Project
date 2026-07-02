# TODO sécurité — GG-project / personal-cloud-api

## Objectif

Renforcer la sécurité et la couverture de tests du projet `personal-cloud-api`, en priorité sur les zones liées à l'authentification, aux autorisations, aux données sensibles et aux services exposant des informations utilisateur.

Ce TODO est destiné à être donné à Codex comme feuille de route. Codex doit avancer par petits lots, produire des tests utiles, ne pas modifier l'architecture sans justification, et toujours expliquer les risques couverts.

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

ne contient pas encore de `collectCoverageFrom`.

Donc le rapport de couverture actuel montre principalement les fichiers déjà touchés par les tests existants, pas toute la surface réelle du backend.

---

## Priorité générale

Ne pas commencer par les fonctionnalités simples.

Commencer par les zones qui peuvent provoquer :

- une fuite de données personnelles ;
- un accès non autorisé ;
- une élévation de privilège ;
- une exposition de secrets ;
- une erreur serveur exploitable ;
- une régression sur l'authentification.

Ordre recommandé :

1. Sécurité / auth / accès ;
2. Services sensibles ;
3. Fonctionnel produit ;
4. Amélioration globale de la couverture Jest.

---

## Shortlist des 5 fichiers à tester en premier

### 1. `security.middleware.ts`

```text
/home/gboileau/GG-Project/personal-cloud-api/src/common/security.middleware.ts
```

Priorité maximale.

Objectif : vérifier que les protections de base HTTP et sécurité applicative sont bien présentes et ne régressent pas.

Tests attendus :

- applique les headers de sécurité attendus ;
- ne bloque pas une requête normale ;
- appelle bien `next()` ;
- gère proprement les cas où `req`, `res` ou certaines propriétés sont minimales / mockées ;
- ne loggue pas de données sensibles ;
- ne dépend pas d'un état global fragile.

---

### 2. `users.service.ts`

```text
/home/gboileau/GG-Project/personal-cloud-api/src/users/users.service.ts
```

Objectif : protéger la gestion des utilisateurs.

Tests attendus :

- création / recherche utilisateur nominale ;
- cas utilisateur introuvable ;
- email invalide ou absent si applicable ;
- protection contre retour excessif de données sensibles ;
- absence de fuite de hash, token ou secret ;
- erreurs repository / base de données correctement gérées ;
- comportement clair si doublon utilisateur.

---

### 3. `admin.controller.ts`

```text
/home/gboileau/GG-Project/personal-cloud-api/src/admin/admin.controller.ts
```

Objectif : vérifier que les actions admin ne sont pas exposées à des utilisateurs non autorisés.

Tests attendus :

- utilisateur non authentifié refusé ;
- utilisateur authentifié mais non admin refusé ;
- utilisateur admin autorisé ;
- vérification des guards / décorateurs utilisés ;
- pas d'action destructive accessible sans rôle admin ;
- réponse propre en cas d'erreur de service.

---

### 4. `vault.service.ts`

```text
/home/gboileau/GG-Project/personal-cloud-api/src/vault/vault.service.ts
```

Objectif : sécuriser le service le plus sensible côté secrets / coffre.

Tests attendus :

- accès filtré par utilisateur ;
- impossible de lire les données vault d'un autre utilisateur ;
- impossible de modifier / supprimer une ressource d'un autre utilisateur ;
- pas de secret exposé dans les erreurs ;
- pas de log de payload sensible ;
- comportement propre si dépendance externe indisponible ;
- cas vide / null / identifiant invalide.

---

### 5. `mail/google.service.ts`

```text
/home/gboileau/GG-Project/personal-cloud-api/src/mail/google.service.ts
```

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

Après la shortlist, continuer avec :

```text
/home/gboileau/GG-Project/personal-cloud-api/src/vault/vaultwarden-bridge.service.ts
/home/gboileau/GG-Project/personal-cloud-api/src/public-contact/public-contact.service.ts
/home/gboileau/GG-Project/personal-cloud-api/src/notes/notes.service.ts
/home/gboileau/GG-Project/personal-cloud-api/src/photos/photos.service.ts
/home/gboileau/GG-Project/personal-cloud-api/src/drive/drive.service.ts
/home/gboileau/GG-Project/personal-cloud-api/src/shares/shares.service.ts
```

Priorité de cette vague :

1. `vaultwarden-bridge.service.ts` ;
2. `public-contact.service.ts` ;
3. `shares.service.ts` ;
4. `drive.service.ts` ;
5. `notes.service.ts` ;
6. `photos.service.ts`.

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
- conserver des tests lisibles et maintenables.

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

Commande minimum à lancer après chaque ajout de tests :

```bash
npm test -- --runInBand
```

Si un seul fichier de test est ajouté, lancer aussi un test ciblé quand possible, par exemple :

```bash
npm test -- security.middleware.spec.ts --runInBand
```

ou :

```bash
npm test -- users.service.spec.ts --runInBand
```

Ne pas considérer le travail comme terminé si la suite complète ne passe pas.

---

## TODO détaillé pour Codex

### Bloc 1 — Sécurité / auth / accès

- [ ] Ajouter ou compléter les tests de `src/common/security.middleware.ts`.
- [ ] Identifier les guards / strategies auth non testés.
- [ ] Ajouter les tests manquants sur les guards critiques.
- [ ] Ajouter ou compléter les tests de `src/users/users.service.ts`.
- [ ] Ajouter ou compléter les tests de `src/admin/admin.controller.ts`.
- [ ] Vérifier que les tests couvrent utilisateur non connecté, utilisateur non autorisé et utilisateur autorisé.

### Bloc 2 — Services sensibles

- [ ] Ajouter ou compléter les tests de `src/vault/vault.service.ts`.
- [ ] Ajouter ou compléter les tests de `src/vault/vaultwarden-bridge.service.ts`.
- [ ] Ajouter ou compléter les tests de `src/mail/google.service.ts`.
- [ ] Ajouter ou compléter les tests de `src/public-contact/public-contact.service.ts`.
- [ ] Vérifier qu'aucun secret, token ou contenu sensible ne peut apparaître dans les erreurs ou les logs.

### Bloc 3 — Fonctionnel produit

- [ ] Ajouter ou compléter les tests de `src/notes/notes.service.ts`.
- [ ] Ajouter ou compléter les tests de `src/photos/photos.service.ts`.
- [ ] Ajouter ou compléter les tests de `src/drive/drive.service.ts`.
- [ ] Ajouter ou compléter les tests de `src/shares/shares.service.ts`.
- [ ] Vérifier les accès croisés entre utilisateurs.

### Bloc 4 — Couverture globale

- [ ] Étudier l'ajout de `collectCoverageFrom` dans `jest.config.js`.
- [ ] Ne pas l'ajouter brutalement si cela rend le rapport inutilisable immédiatement.
- [ ] Proposer une configuration progressive.
- [ ] Identifier les fichiers critiques toujours à zéro couverture.
- [ ] Créer une liste priorisée des prochains fichiers à tester.

---

## Instruction directe à donner à Codex

```text
Tu travailles sur GG-project, dans le backend personal-cloud-api.

Objectif immédiat : améliorer les tests de sécurité sans casser la suite existante.

Contexte :
- Il n'y a pas de TODO/FIXME utile dans les tests.
- Il n'y a pas de tests désactivés.
- La suite actuelle passe : 15 suites, 85 tests, avec `npm test -- --runInBand`.
- Le fichier `src/common/current-user.decorator.spec.ts` est déjà couvert et vert.
- Le vrai backlog est dans les fichiers importants sans `*.spec.ts` adjacent.
- Environ 110 fichiers importants existent, seulement 10 ont un spec adjacent.
- Les domaines les moins couverts sont `mail`, `notes`, `settings`, `common`, `admin`, `photos`.
- `jest.config.js` n'a pas encore de `collectCoverageFrom`, donc la couverture actuelle ne reflète pas toute la surface réelle.

Ordre de priorité :
1. `src/common/security.middleware.ts`
2. `src/users/users.service.ts`
3. `src/admin/admin.controller.ts`
4. `src/vault/vault.service.ts`
5. `src/mail/google.service.ts`

Règles :
- Commence par lire le fichier ciblé et les tests similaires existants.
- N'ajoute pas de `skip`, pas de `todo`, pas de test vide.
- Ne supprime aucun test existant.
- Ne fais aucun appel réseau réel.
- Mocke les dépendances externes.
- Couvre le happy path, les cas limites et les cas sécurité.
- Vérifie les accès non authentifiés, non autorisés et autorisés quand c'est pertinent.
- Vérifie qu'aucun secret, token ou payload sensible n'est exposé dans les erreurs ou les logs quand c'est pertinent.
- Ne modifie pas l'architecture applicative sauf si c'est strictement nécessaire pour tester correctement.

Première tâche :
Ajoute un fichier de test pour `src/common/security.middleware.ts` ou complète le test existant s'il existe.

Avant de coder, réponds avec :
1. les risques sécurité du fichier ;
2. les cas de test que tu vas créer ;
3. les mocks nécessaires ;
4. les fichiers que tu vas modifier.

Après avoir codé, lance :

`npm test -- --runInBand`

Puis donne :
1. le résumé des changements ;
2. la liste des tests ajoutés ;
3. le résultat exact de la commande ;
4. les risques restants.
```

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
- la suite complète passe avec `npm test -- --runInBand`.

---

## Note importante

Le but n'est pas de gonfler artificiellement la couverture.

Le but est de verrouiller les zones où une régression peut avoir un impact réel : auth, accès, données personnelles, secrets, intégrations externes, coffre, mail, partage et stockage.
