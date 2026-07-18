# TODO — Finaliser l’agent CV privé entièrement en TypeScript

## Objectif

Finaliser l’intégration de l’agent CV directement dans GG-Project, exclusivement avec les technologies déjà utilisées par le projet :

- NestJS et TypeScript pour l’API ;
- Angular et TypeScript pour le frontend ;
- MongoDB pour la persistance ;
- la stack Docker existante de GG-Project.

Aucun code Python, service Streamlit, conteneur Python, dépôt monté ou sous-domaine séparé ne doit être introduit.

## État de départ

### Dépôt principal

```text
guillaumeboileaupro/GG-Project
```

### Branche

```text
agent/integrate-private-cv-agent-v2
```

### Sous-modules attendus

```text
personal-cloud-api
7a61524dd76f07e82b4b5fb11fcff191b1cead52

personal-cloud-front
a214ce23aa7fca5f8bab0b4bd29d58e6d1db00b8

personal-cloud-infra
9c79d5bcc7590e5af867339df182b9e9212121ee
```

## Contraintes absolues

- [ ] Ne jamais ajouter de fichier `.py`.
- [ ] Ne jamais utiliser une image Docker Python.
- [ ] Ne jamais ajouter Streamlit.
- [ ] Ne jamais monter le dépôt `guillaumeboileaupro/CV` dans GG-Project.
- [ ] Ne jamais ajouter de port `8501`.
- [ ] Ne jamais ajouter de sous-domaine `cv-agent.<DOMAIN_BASE>`.
- [ ] Ne jamais ajouter de script `scripts/cv-agent/manage.sh`.
- [ ] Ne jamais publier automatiquement un CV ciblé sur `/cv` ou `/public/cv`.
- [ ] Ne jamais modifier le profil public MongoDB pendant la génération.
- [ ] Ne jamais inventer une expérience, compétence, date, entreprise, diplôme ou résultat.
- [ ] Ne jamais commiter de clé d’API.
- [ ] Ne jamais accepter une couverture inférieure à 95 % sur le code TypeScript ajouté ou modifié pour l’agent CV.
- [ ] Mesurer séparément les lignes, fonctions, branches et instructions.
- [ ] Faire échouer automatiquement la CI si une seule de ces quatre métriques descend sous 95 %.
- [ ] Ne pas augmenter artificiellement la couverture en excluant du code métier, en ignorant des branches ou en ajoutant des commentaires de type `istanbul ignore`.

## Architecture à conserver

### API

Le module `src/cv-agent/` doit contenir :

```text
cv-agent.module.ts
cv-agent.controller.ts
cv-agent.service.ts
cv-agent-generator.service.ts
dto/cv-application.dto.ts
schemas/cv-application.schema.ts
cv-agent-generator.service.spec.ts
```

Routes privées :

```text
GET    /cv-agent
GET    /cv-agent/:id
POST   /cv-agent/generate
PATCH  /cv-agent/:id
DELETE /cv-agent/:id
```

Toutes les routes doivent utiliser :

```text
JwtAuthGuard
AdminOnlyGuard
```

Toutes les requêtes MongoDB doivent filtrer par `userId`.

### Frontend

La page intégrée reste :

```text
/admin/cv-agent
```

Elle doit être protégée par `AdminGuard` et utiliser directement l’API `/cv-agent`.

Elle ne doit contenir :

- aucun lien vers Streamlit ;
- aucune URL `cv-agent.localhost` ;
- aucune ouverture dans un nouvel onglet vers un service externe ;
- aucune mention d’un service optionnel à démarrer.

### Persistance

La collection privée est :

```text
cv_applications
```

Chaque document doit contenir au minimum :

- `userId` ;
- entreprise ;
- poste ;
- lien et texte de l’offre ;
- langue ;
- statut ;
- moteur utilisé ;
- modèle éventuel ;
- analyse ;
- CV ciblé ;
- lettre ;
- notes ;
- dates de création et modification.

## Vérifications Git

Depuis la racine :

```bash
git status --short
git branch --show-current
git submodule status
git diff main...HEAD --stat
git diff main...HEAD
```

Vérifier que les anciens fichiers ont disparu :

```bash
find . -path '*/node_modules' -prune -o \
  \( -name '*.py' -o -name '*streamlit*' -o -name 'cv-agent.Dockerfile' -o -name 'docker-compose.cv-agent*.yml' \) \
  -print
```

Le résultat ne doit contenir aucun fichier ajouté par cette intégration.

Rechercher les anciennes références :

```bash
git grep -nE 'streamlit|python:3|run_cv_agent\.py|cv-agent\.localhost|CV_AGENT_SOURCE_DIR|CV_AGENT_UID|CV_AGENT_GID|8501'
```

Aucune occurrence liée à l’intégration ne doit rester.

## Validation de l’API

Dans `personal-cloud-api` :

```bash
npm ci
npm run build
npm run lint
npm run test:cov -- --runInBand
```

### Contrôles TypeScript

- [ ] Aucun `any` ajouté dans le module.
- [ ] Les données LLM sont traitées comme `unknown` puis validées.
- [ ] Les identifiants MongoDB invalides renvoient une erreur contrôlée.
- [ ] Les documents sont toujours limités au propriétaire.
- [ ] Les DTO imposent des longueurs maximales.
- [ ] Le texte d’offre exige au moins 50 caractères.
- [ ] Le délai de l’appel externe est limité.
- [ ] Une erreur du fournisseur déclenche le moteur local.
- [ ] La clé n’est jamais incluse dans une réponse ou un log.

### Tests supplémentaires à ajouter

- [ ] Génération locale avec profil complet.
- [ ] Génération locale avec profil vide.
- [ ] Classement des expériences par pertinence.
- [ ] Absence d’invention lorsque le profil ne contient aucune expérience.
- [ ] Réponse LLM JSON valide.
- [ ] Réponse LLM non JSON.
- [ ] Réponse HTTP non 2xx.
- [ ] Expiration du délai.
- [ ] Liste limitée au `userId` courant.
- [ ] Lecture interdite d’une candidature appartenant à un autre utilisateur.
- [ ] Modification interdite d’une candidature appartenant à un autre utilisateur.
- [ ] Suppression interdite d’une candidature appartenant à un autre utilisateur.
- [ ] Validation des statuts autorisés.
- [ ] Contrôleur couvert pour toutes les routes et les paramètres transmis au service.
- [ ] Service couvert pour les succès, erreurs MongoDB, identifiants invalides et documents absents.

### Couverture API obligatoire

La couverture doit être calculée sur tout le code exécutable ajouté ou modifié pour cette fonctionnalité, notamment :

```text
src/cv-agent/cv-agent.controller.ts
src/cv-agent/cv-agent.service.ts
src/cv-agent/cv-agent-generator.service.ts
```

Les fichiers purement déclaratifs peuvent être exclus uniquement lorsqu’ils ne contiennent aucune logique exécutable :

```text
*.module.ts
dto/**
schemas/**
```

Seuils minimaux obligatoires :

```text
lines:      95 %
functions:  95 %
branches:   95 %
statements: 95 %
```

À faire :

- [ ] Ajouter des seuils `coverageThreshold` explicites dans la configuration Jest.
- [ ] Utiliser un seuil ciblé sur `src/cv-agent/**/*.ts` ou sur chaque fichier métier concerné.
- [ ] Faire échouer `npm run test:cov` sous 95 % pour une seule métrique.
- [ ] Vérifier que le rapport affiche les quatre valeurs exactes.
- [ ] Ajouter les tests manquants au lieu d’exclure des lignes difficiles à tester.
- [ ] Ne pas compter les tests eux-mêmes dans la couverture.

## Validation du frontend

Dans `personal-cloud-front` :

```bash
npm ci
npm run build
npm run lint
npm run test -- --watch=false --browsers=ChromeHeadless --code-coverage
```

### Contrôles Angular

- [ ] Le composant se charge.
- [ ] La liste est chargée au démarrage.
- [ ] Un formulaire incomplet n’est pas envoyé.
- [ ] Une offre valide appelle `POST /cv-agent/generate`.
- [ ] La candidature créée apparaît en tête de liste.
- [ ] Le détail affiche l’analyse, le CV ciblé et la lettre.
- [ ] La mise à jour du statut fonctionne.
- [ ] Les notes privées sont enregistrées.
- [ ] La suppression exige une confirmation.
- [ ] L’export JSON contient uniquement la candidature sélectionnée.
- [ ] Les erreurs API sont affichées clairement.
- [ ] Le bouton de génération est désactivé pendant la requête.
- [ ] L’interface reste utilisable sur mobile.
- [ ] Le service Angular couvre chaque appel HTTP et chaque chemin d’erreur.
- [ ] Le composant couvre les succès, erreurs, états de chargement, confirmations et validations du formulaire.

### Couverture frontend obligatoire

La couverture doit inclure au minimum :

```text
src/app/features/admin/admin-cv-agent-page.component.ts
src/app/features/admin/cv-agent.service.ts
```

Seuils minimaux obligatoires :

```text
lines:      95 %
functions:  95 %
branches:   95 %
statements: 95 %
```

À faire :

- [ ] Activer `karma-coverage` pour l’exécution CI dédiée à l’agent CV.
- [ ] Configurer les seuils à 95 % pour les quatre métriques.
- [ ] Ajouter une commande npm dédiée, par exemple `test:cv-agent:coverage`.
- [ ] Limiter cette commande aux tests et fichiers de la fonctionnalité sans masquer une dépendance réellement exécutée.
- [ ] Faire échouer la commande dès qu’une métrique est à 94,99 % ou moins.
- [ ] Tester les branches conditionnelles, et pas uniquement les chemins de succès.
- [ ] Ne pas utiliser `/* istanbul ignore */`, `/* c8 ignore */` ou une exclusion équivalente pour atteindre artificiellement le seuil.

## Moteur local TypeScript

Vérifier que le moteur local :

- extrait des mots-clés sans conserver les mots vides ;
- compare les mots-clés au contenu réel du profil ;
- classe les expériences sans en créer ;
- sélectionne les compétences existantes ;
- signale les mots-clés absents comme écarts ;
- produit des recommandations de prudence factuelle ;
- conserve le CV public intact.

Le moteur local doit fonctionner sans aucune clé externe.

## Fournisseur externe optionnel

Variables autorisées :

```env
CV_AGENT_API_URL=
CV_AGENT_API_KEY=
CV_AGENT_MODEL=
```

Règles :

- [ ] Les trois variables sont nécessaires pour activer le fournisseur.
- [ ] Aucune valeur par défaut de modèle susceptible de devenir obsolète n’est codée.
- [ ] L’URL doit être l’endpoint complet compatible avec les messages de chat.
- [ ] La réponse doit être du JSON strict.
- [ ] Les données retournées doivent être normalisées avant stockage.
- [ ] Une réponse invalide ne doit pas être stockée telle quelle.
- [ ] En cas d’échec, le moteur local doit prendre le relais.

## Séparation avec le CV public

Avant la génération :

```bash
curl -s http://localhost:8088/api/cv/profile-json > /tmp/cv-public-before.json
curl -s http://localhost:8088/api/cv/latest > /tmp/cv-latest-before.json
```

Générer une candidature puis exécuter :

```bash
curl -s http://localhost:8088/api/cv/profile-json > /tmp/cv-public-after.json
curl -s http://localhost:8088/api/cv/latest > /tmp/cv-latest-after.json

diff -u /tmp/cv-public-before.json /tmp/cv-public-after.json
diff -u /tmp/cv-latest-before.json /tmp/cv-latest-after.json
```

Les deux comparaisons doivent être vides.

## Sécurité

- [ ] Un utilisateur non connecté reçoit `401`.
- [ ] Un utilisateur non administrateur reçoit `403`.
- [ ] La page Angular n’est pas visible sans `AdminGuard`.
- [ ] Aucun endpoint public n’expose les candidatures.
- [ ] Le texte complet de l’offre n’apparaît pas dans les logs.
- [ ] La clé du fournisseur ne quitte jamais l’API.
- [ ] Les erreurs externes ne renvoient pas d’en-têtes sensibles.
- [ ] Les limites globales de taille de requête restent actives.

## Persistance

Créer une candidature, redémarrer l’API, puis vérifier :

- [ ] la candidature existe toujours ;
- [ ] le statut est conservé ;
- [ ] les notes sont conservées ;
- [ ] le CV ciblé et la lettre sont conservés ;
- [ ] aucune donnée n’est écrite dans le dépôt Git ;
- [ ] aucun fichier local Python ou SQLite n’est créé.

## Export

L’export JSON actuel doit rester strictement privé côté navigateur.

Pour un futur export PDF :

- utiliser une bibliothèque Node/TypeScript maintenue ou la génération HTML/PDF déjà disponible dans le projet ;
- ne pas lancer de script Python ;
- ne pas dépendre du dépôt historique `CV` ;
- ne pas publier automatiquement le PDF ;
- ajouter des tests de contenu et de nom de fichier.

## Infrastructure

Aucun nouveau service n’est requis.

Vérifier que `personal-cloud-infra` ne contient pas :

```text
cv-agent.Dockerfile
docker-compose.cv-agent.yml
docker-compose.cv-agent.prod.yml
```

Vérifier aussi l’absence de :

```text
traefik.http.routers.cv-agent
STREAMLIT_SERVER_PORT
CV_AGENT_SOURCE_DIR
CV_AGENT_MIDDLEWARE
```

## CI

Le workflow `Monorepo CI` doit réussir pour :

- [ ] shared ;
- [ ] api ;
- [ ] front.

Étapes obligatoires :

- [ ] checkout des sous-modules ;
- [ ] audit des types ;
- [ ] build shared ;
- [ ] lint shared ;
- [ ] tests shared ;
- [ ] build API ;
- [ ] lint API ;
- [ ] tests API avec couverture ;
- [ ] contrôle API à 95 % minimum pour lignes, fonctions, branches et instructions ;
- [ ] build frontend ;
- [ ] lint frontend ;
- [ ] tests frontend avec couverture ;
- [ ] contrôle frontend à 95 % minimum pour lignes, fonctions, branches et instructions.

La CI doit être rouge lorsqu’une seule métrique descend sous le seuil. Un simple succès des tests sans contrôle de couverture n’est pas suffisant.

## Critères d’acceptation

Le travail est terminé uniquement si :

- [ ] aucune trace de l’intégration Python ne reste dans le diff ;
- [ ] l’agent fonctionne dans NestJS et Angular ;
- [ ] les candidatures sont privées et persistantes ;
- [ ] le CV public ne change jamais automatiquement ;
- [ ] le moteur local fonctionne sans clé ;
- [ ] le fournisseur externe est optionnel ;
- [ ] aucune clé réelle n’est commitée ;
- [ ] les tests API et frontend passent ;
- [ ] la couverture API atteint au minimum 95 % sur les lignes, fonctions, branches et instructions du code de l’agent CV ;
- [ ] la couverture frontend atteint au minimum 95 % sur les lignes, fonctions, branches et instructions du code de l’agent CV ;
- [ ] les seuils sont réellement bloquants dans la CI ;
- [ ] aucun mécanisme d’exclusion artificielle n’est utilisé ;
- [ ] la CI complète est verte ;
- [ ] la PR décrit uniquement l’architecture TypeScript finale.

## Compte rendu final attendu

Indiquer :

1. les fichiers supprimés ;
2. les fichiers TypeScript ajoutés ou modifiés ;
3. la raison de chaque modification ;
4. les commandes de test réellement exécutées ;
5. les résultats `PASS`, `FAIL` ou `NON EXÉCUTÉ` ;
6. les pourcentages exacts de couverture API pour les lignes, fonctions, branches et instructions ;
7. les pourcentages exacts de couverture frontend pour les lignes, fonctions, branches et instructions ;
8. l’état des seuils bloquants de la CI ;
9. l’état général de la CI ;
10. les points restant réellement à faire.

Ne jamais annoncer un test ou un niveau de couverture comme réussi s’il n’a pas été exécuté et mesuré.