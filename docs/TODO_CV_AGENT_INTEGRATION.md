# TODO — Finaliser l’intégration privée de l’agent CV dans GG-Project

## Objectif général

Finaliser, tester et sécuriser l’intégration de l’agent de candidature dans `GG-Project` en maintenant une séparation stricte entre :

1. le **CV général public**, visible sur `/cv` et `/public/cv` ;
2. les **CV ciblés associés à des offres d’emploi**, conservés exclusivement dans l’espace privé de l’agent.

Un CV ciblé ne doit jamais remplacer automatiquement le CV général public.

---

## 1. État de départ

### Dépôt principal

```text
guillaumeboileaupro/GG-Project
```

### Branche de travail

```text
agent/integrate-private-cv-agent-v2
```

### Pull request

```text
PR #1 — feat(cv): integrate private CV agent
```

La pull request est actuellement en brouillon.

### Révisions de sous-modules attendues

```text
personal-cloud-api
ac13fd4880a3153866477b796ab0708980d89266

personal-cloud-front
b17db18003d06ec870e7cb305a162f9af38bfa72

personal-cloud-infra
ff2bb86698214d0fbe85b51e43000495e1485b09
```

L’ancien pointeur API suivant a disparu après une réécriture d’historique et ne doit pas être rétabli :

```text
7b4577a362869f76314ba9bc08b53a8db32bac20
```

---

## 2. Contraintes absolues

### 2.1 Préserver le CV public général

Les routes suivantes doivent continuer à afficher le CV général :

```text
/cv
/public/cv
```

Le contenu doit rester alimenté par les données générales existantes dans `GG-Project`.

Ne jamais utiliser automatiquement comme source publique :

- le dernier CV généré ;
- le dernier fichier LaTeX modifié ;
- le dernier dossier de candidature ;
- le dernier PDF compilé ;
- le dernier CV ciblé pour une entreprise ;
- un fichier situé dans `applications/` du projet de l’agent.

### 2.2 Interdire la publication automatique

Aucune action de l’agent ne doit appeler automatiquement les routes suivantes :

```text
/cv
/cv/me
/cv/latest
/cv/profile-json
/cv/helper/profile
```

Aucune génération ciblée ne doit modifier le profil public dans MongoDB.

Une éventuelle publication d’un nouveau CV général devra être une fonctionnalité séparée, explicite et confirmée manuellement. Cette fonctionnalité n’est pas demandée ici.

### 2.3 Préserver toutes les données de l’agent

Ne pas reconstruire, vider ou remplacer :

```text
data/profile.db
applications/
templates/
assets/
generated/
output/
preview/
```

Ne pas :

- supprimer les anciens CV ;
- déplacer automatiquement les fichiers existants ;
- réinitialiser la base SQLite ;
- remplacer le projet par un squelette minimal ;
- exécuter `git reset --hard` ou `git clean -fd` ;
- écraser un checkout existant.

### 2.4 Ne jamais commiter de secrets

Ne jamais ajouter de valeur réelle pour :

```text
GEMINI_API_KEY
GROQ_API_KEY
OPENROUTER_API_KEY
CEREBRAS_API_KEY
MISTRAL_API_KEY
GITHUB_MODELS_TOKEN
OPENAI_API_KEY
SUBMODULES_PAT
```

Les fichiers suivants ne doivent jamais être suivis par Git :

```text
.env
.env.local
.env.prod
.streamlit/secrets.toml
data/profile.db
*.sqlite
*.sqlite3
*.pem
*.key
```

Avant chaque commit, exécuter :

```bash
git status --short
git diff --cached
git grep -nE '(API_KEY|TOKEN|SECRET|PASSWORD)='
```

Les noms de variables et les valeurs d’exemple vides sont autorisés. Les valeurs réelles ne le sont pas.

---

## 3. Vérifier l’état Git avant toute modification

Depuis la racine de `GG-Project` :

```bash
git status --short
git branch --show-current
git log --oneline -10
git submodule status
git diff main...HEAD --stat
git diff main...HEAD
```

Vérifier que la branche active est :

```text
agent/integrate-private-cv-agent-v2
```

Synchroniser les sous-modules sans modifier arbitrairement leurs branches :

```bash
git submodule sync --recursive
git submodule update --init --recursive
```

Dans chaque sous-module concerné :

```bash
git status --short
git log --oneline -5
```

Si un sous-module contient des changements non commités :

1. ne rien supprimer ;
2. ne pas changer de branche de force ;
3. signaler précisément les fichiers concernés ;
4. préserver les modifications pendant toute l’intervention.

---

## 4. Vérifier les fichiers déjà ajoutés

### Dépôt principal

```text
.gitignore
docs/CV_AGENT_INTEGRATION.md
docs/TODO_CV_AGENT_INTEGRATION.md
scripts/cv-agent/manage.sh
```

### Frontend

```text
src/app/app.routes.ts
src/app/features/admin/admin.component.html
src/app/features/admin/admin-cv-agent-page.component.ts
src/app/features/admin/admin-cv-agent-page.component.html
src/app/features/admin/admin-cv-agent-page.component.css
src/app/features/admin/admin-cv-agent-page.component.spec.ts
```

### Infrastructure

```text
cv-agent.Dockerfile
docker-compose.cv-agent.yml
docker-compose.cv-agent.prod.yml
```

Ne pas réécrire un fichier entier lorsqu’une correction ponctuelle suffit. Préserver les commentaires, le format et les conventions du dépôt.

---

## 5. Vérifier l’URL de l’agent dans le frontend

La page suivante doit construire une URL correcte :

```text
/admin/cv-agent
```

### Cas local par défaut

Depuis :

```text
http://localhost:8088
http://app.localhost:8088
http://gg-project.localhost:8088
```

le lien doit être :

```text
http://cv-agent.localhost:8088
```

### Cas local avec port personnalisé

Depuis :

```text
http://app.localhost:8090
```

le lien doit être :

```text
http://cv-agent.localhost:8090
```

### Cas production

Depuis :

```text
https://gg-project.fr
https://www.gg-project.fr
```

le lien doit être :

```text
https://cv-agent.gg-project.fr
```

### Tests à compléter

Tester précisément :

- l’exécution sans objet `window` ;
- `localhost` ;
- `127.0.0.1` ;
- un sous-domaine `.localhost` ;
- le port `8088` ;
- un port local personnalisé ;
- le domaine racine de production ;
- le domaine de production avec `www`.

Éviter les assertions trop vagues comme :

```typescript
expect(url).toContain("cv-agent.");
```

Tester les URL exactes et restaurer proprement toute modification de `window.location` dans les tests.

---

## 6. Vérifier la protection de la route d’administration

La route suivante doit rester protégée par `AdminGuard` :

```text
/admin/cv-agent
```

Vérifier que :

- un utilisateur non connecté est redirigé vers la connexion ;
- un utilisateur connecté non administrateur ne peut pas ouvrir la page ;
- un administrateur peut ouvrir la page ;
- le lien n’apparaît pas dans un espace public ;
- aucun composant public ne référence directement l’agent ;
- le service direct reste protégé même si l’utilisateur connaît son sous-domaine.

Ajouter les tests manquants sans diminuer la couverture existante.

---

## 7. Vérifier le service Docker

### 7.1 Commande de démarrage

Le conteneur doit exécuter :

```text
scripts/run_cv_agent.py
```

avec une commande équivalente à :

```bash
streamlit run scripts/run_cv_agent.py \
  --server.address=0.0.0.0 \
  --server.port=8501 \
  --browser.gatherUsageStats=false
```

### 7.2 Dépendances Python

Analyser les imports réellement utilisés :

```bash
grep -R "^import " cv-agent/scripts cv-agent/src
grep -R "^from " cv-agent/scripts cv-agent/src
```

Comparer ces imports avec les bibliothèques installées dans `cv-agent.Dockerfile`.

Ajouter uniquement les dépendances réellement nécessaires. Ne pas modifier les imports du projet uniquement pour contourner une dépendance absente dans l’image.

### 7.3 Dépendances LaTeX

Vérifier la disponibilité de :

```text
latexmk
pdflatex
xelatex
biber
fontawesome5
academicons
geometry
paracol
biblatex
hyperref
xcolor
```

Compiler au moins un CV AltaCV représentatif du corpus existant.

Ne pas alléger les paquets TeX tant qu’une compilation complète n’a pas été validée.

### 7.4 Droits de fichiers

Le conteneur doit utiliser l’UID et le GID de l’utilisateur hôte :

```bash
CV_AGENT_UID="$(id -u)"
CV_AGENT_GID="$(id -g)"
```

Après génération, vérifier :

```bash
ls -ln cv-agent/data
ls -ln cv-agent/applications
ls -ln cv-agent/generated
```

Les fichiers générés ne doivent pas appartenir à `root`.

### 7.5 Répertoire HOME

Le conteneur utilise :

```text
/tmp/cv-agent-home
```

Vérifier que ce répertoire est créé et accessible par l’utilisateur non root avant le démarrage de Streamlit.

Ne pas utiliser `/root` lorsque le service fonctionne avec un autre UID.

### 7.6 Sécurité du conteneur

Conserver et vérifier :

```yaml
security_opt:
  - no-new-privileges:true
cap_drop:
  - ALL
```

Vérifier également :

- l’absence de mode privilégié ;
- l’absence de montage du socket Docker ;
- l’absence de publication directe du port `8501` sur l’hôte ;
- les limites CPU, mémoire et PID ;
- l’absence de secrets dans les couches de l’image.

---

## 8. Vérifier le montage du projet privé

Le montage attendu est :

```yaml
- ${CV_AGENT_SOURCE_DIR:-../cv-agent}:/app
```

Le script de gestion doit transmettre un chemin absolu pour éviter toute ambiguïté de résolution Compose.

Tester les deux configurations suivantes.

### Checkout placé dans GG-Project

```text
GG-Project/cv-agent/
```

### Checkout existant ailleurs

```bash
export CV_AGENT_SOURCE_DIR=/home/gboileau/Documents/CV
```

Dans les deux cas, vérifier que :

- Streamlit démarre ;
- `data/profile.db` est trouvé ;
- les anciens CV sont visibles ;
- les nouvelles candidatures sont écrites dans le bon dépôt ;
- aucun second dossier `data/` vide n’est créé ailleurs ;
- le dépôt Git de l’agent reste fonctionnel.

---

## 9. Vérifier le script de gestion

Fichier :

```text
scripts/cv-agent/manage.sh
```

### Commandes attendues

```bash
bash scripts/cv-agent/manage.sh init
bash scripts/cv-agent/manage.sh up
bash scripts/cv-agent/manage.sh down
bash scripts/cv-agent/manage.sh logs
bash scripts/cv-agent/manage.sh up-prod
bash scripts/cv-agent/manage.sh down-prod
bash scripts/cv-agent/manage.sh logs-prod
```

### Vérifications obligatoires

#### Syntaxe Bash

```bash
bash -n scripts/cv-agent/manage.sh
```

#### Initialisation sans checkout

Le dépôt doit être cloné dans :

```text
GG-Project/cv-agent/
```

#### Checkout déjà présent

Le script doit afficher un message clair et ne rien modifier.

#### Chemin existant mais non Git

Le script doit refuser d’écraser le dossier.

#### Checkout incomplet

Si le fichier suivant est absent :

```text
scripts/run_cv_agent.py
```

le script doit s’arrêter avec un message explicite.

#### Environnement local

Ordre de sélection attendu :

1. `.env.local` ;
2. `.env`.

Ne jamais utiliser automatiquement `.env.prod` pour une commande locale.

#### Environnement de production

Les commandes de production doivent exiger :

```text
.env.prod
docker-compose.prod.yml
docker-compose.cv-agent.prod.yml
```

#### Gestion des erreurs

Conserver :

```bash
set -euo pipefail
```

Toute étape obligatoire doit provoquer un arrêt immédiat en cas d’erreur.

---

## 10. Valider la configuration Compose locale

Utiliser `.env.local` s’il existe, sinon `.env` :

```bash
docker compose \
  --env-file personal-cloud-infra/.env.local \
  -f personal-cloud-infra/docker-compose.yml \
  -f personal-cloud-infra/docker-compose.cv-agent.yml \
  --profile cv-agent \
  config
```

Vérifier dans la sortie finale :

- le chemin absolu monté dans `/app` ;
- le réseau Traefik ;
- le port interne `8501` ;
- la règle `Host(cv-agent.localhost)` ;
- le middleware d’authentification ;
- l’UID et le GID ;
- les limites CPU, mémoire et PID ;
- `cap_drop: ALL` ;
- `no-new-privileges:true` ;
- l’absence de port hôte directement exposé ;
- l’absence de secret réel dans les sorties partagées.

Corriger toute erreur de fusion entre les fichiers Compose.

---

## 11. Valider la configuration Compose de production

```bash
docker compose \
  --env-file personal-cloud-infra/.env.prod \
  -f personal-cloud-infra/docker-compose.yml \
  -f personal-cloud-infra/docker-compose.prod.yml \
  -f personal-cloud-infra/docker-compose.cv-agent.yml \
  -f personal-cloud-infra/docker-compose.cv-agent.prod.yml \
  --profile cv-agent \
  config
```

Vérifier que la configuration finale utilise :

```text
cv-agent.${DOMAIN_BASE}
```

et :

```text
entrypoints: websecure
tls: true
certresolver: le
tls.options: default@file
```

Le routeur de production ne doit pas rester sur l’entrypoint HTTP `web`.

Le port `8501` ne doit jamais être publié directement sur l’hôte.

---

## 12. Vérifier l’authentification Traefik

La configuration utilise par défaut :

```text
traefik-auth@file
```

Rechercher sa définition réelle :

```bash
grep -R "traefik-auth" personal-cloud-infra
```

Vérifier que ce middleware existe et correspond à une authentification réellement configurée.

Tester sans authentification :

```bash
curl -I http://cv-agent.localhost:8088
```

La réponse ne doit pas donner directement accès à Streamlit.

Après authentification, la page doit être accessible.

Si le middleware n’existe pas, utiliser un middleware existant et documenté. Ne pas inventer un nouveau nom sans ajouter sa configuration.

Ne pas supprimer :

```text
security-headers@file
global-ratelimit@file
req-inflight@file
```

---

## 13. Rendre le dépôt source réellement privé

Vérifier la visibilité du dépôt :

```text
guillaumeboileaupro/CV
```

S’il est encore public :

- ne pas considérer le déploiement comme prêt ;
- indiquer que le service web est protégé mais que le code et l’historique restent publics ;
- ne pas ajouter de secrets dans le dépôt ;
- ne pas supprimer l’historique ;
- ne pas créer une nouvelle copie publique.

La solution attendue est :

1. passer le dépôt existant en privé ;
2. vérifier les accès SSH ;
3. vérifier les accès de la CI si elle doit le lire ;
4. vérifier que `manage.sh init` peut encore le cloner.

---

## 14. Auditer les fichiers sensibles du dépôt de l’agent

```bash
find cv-agent -maxdepth 4 \
  \( -name ".env" \
  -o -name ".env.*" \
  -o -name "*.db" \
  -o -name "*.sqlite" \
  -o -name "*.sqlite3" \
  -o -name "secrets.toml" \
  -o -name "*.key" \
  -o -name "*.pem" \) \
  -print
```

Vérifier également l’historique, sans afficher le contenu des secrets :

```bash
git -C cv-agent log --all --stat -- .env .env.local .streamlit/secrets.toml
```

Si un secret historique est trouvé :

- identifier le fichier et le commit ;
- demander la rotation du secret ;
- ne pas publier sa valeur ;
- ne pas réécrire l’historique sans demande explicite.

---

## 15. Tester l’application de l’agent

### 15.1 Démarrage

```bash
bash scripts/cv-agent/manage.sh up
bash scripts/cv-agent/manage.sh logs
```

Vérifier les erreurs possibles :

- import Python manquant ;
- permission refusée ;
- base SQLite inaccessible ;
- chemin LaTeX incorrect ;
- module Streamlit absent ;
- modèle LLM invalide ;
- HOME non accessible ;
- erreur de montage du projet.

### 15.2 Accès

Tester :

```text
http://cv-agent.localhost:8088
```

Puis tester le bouton depuis :

```text
/admin/cv-agent
```

Les deux doivent pointer vers le même service.

### 15.3 Données existantes

Vérifier que l’application retrouve :

- le profil existant ;
- les CV historiques ;
- les modèles ;
- les candidatures précédentes ;
- les paramètres enregistrés ;
- les informations de mémoire.

### 15.4 Candidature de test

Utiliser une offre factice ou non sensible.

Vérifier que l’agent peut :

1. analyser l’offre ;
2. sélectionner les expériences pertinentes ;
3. générer un CV ciblé ;
4. générer une lettre si la fonction existe ;
5. compiler le PDF ;
6. sauvegarder les fichiers dans le dépôt privé ;
7. conserver les résultats après redémarrage.

### 15.5 Non-régression du CV public

Avant la génération :

```bash
curl -s http://localhost:8088/api/cv/profile-json > /tmp/cv-public-before.json
curl -s http://localhost:8088/api/cv/latest > /tmp/cv-latest-before.json
```

Après la génération :

```bash
curl -s http://localhost:8088/api/cv/profile-json > /tmp/cv-public-after.json
curl -s http://localhost:8088/api/cv/latest > /tmp/cv-latest-after.json
```

Comparer :

```bash
diff -u /tmp/cv-public-before.json /tmp/cv-public-after.json
diff -u /tmp/cv-latest-before.json /tmp/cv-latest-after.json
```

Aucun changement provoqué par la génération ciblée ne doit apparaître.

---

## 16. Tester la persistance après redémarrage

Créer une candidature de test, puis :

```bash
bash scripts/cv-agent/manage.sh down
bash scripts/cv-agent/manage.sh up
```

Vérifier que :

- la candidature existe toujours ;
- le PDF existe toujours ;
- la base SQLite est intacte ;
- les fichiers appartiennent à l’utilisateur hôte ;
- aucun volume Docker vide ne masque le dossier `data/` ;
- aucun fichier n’a été créé sous `/root`.

---

## 17. Tester le frontend

Dans `personal-cloud-front` :

```bash
npm ci
npm run build
npm run lint
npm run test -- --watch=false --browsers=ChromeHeadless
```

Vérifier particulièrement :

- le test du nouveau composant ;
- le routage `/admin/cv-agent` ;
- l’import du composant standalone ;
- la compilation du template ;
- `[href]="agentUrl"` ;
- `RouterLink` ;
- les tests exacts de construction des URL ;
- l’absence d’erreur TypeScript ;
- l’absence de régression sur le CV public.

---

## 18. Tester le module partagé et l’API

### Module partagé

```bash
cd personal-cloud-shared
npm ci
npm run build
npm run lint
npm run test
```

### API

```bash
cd ../personal-cloud-api
npm ci
npm run build
npm run lint
npm run test -- --runInBand
```

Ne pas ajouter de nouvel endpoint API pour l’agent dans cette étape. L’agent doit rester un service séparé.

---

## 19. Vérifier la CI

Le workflow `Monorepo CI` doit être vert pour :

```text
shared
api
front
```

Vérifier les étapes :

- checkout des sous-modules ;
- audit des types ;
- installation des dépendances ;
- build, lint et tests du module partagé ;
- build, lint et tests API ;
- build, lint et tests frontend.

Si le checkout des sous-modules échoue :

1. identifier le sous-module exact ;
2. vérifier que son SHA existe ;
3. vérifier les droits du token ;
4. ne pas remplacer arbitrairement le pointeur par `main` ;
5. utiliser un commit accessible correspondant au contenu attendu.

---

## 20. Configurer et vérifier le DNS de production

Le sous-domaine attendu est :

```text
cv-agent.gg-project.fr
```

Il doit pointer vers le même serveur que `gg-project.fr`.

Tester :

```bash
dig +short cv-agent.gg-project.fr
curl -I https://cv-agent.gg-project.fr
```

Ne pas annoncer le service comme déployé tant que le DNS n’est pas réellement configuré.

---

## 21. Vérifier HTTPS et les en-têtes de sécurité

Après configuration DNS et démarrage en production :

```bash
curl -Iv https://cv-agent.gg-project.fr
```

Vérifier :

- certificat valide ;
- nom de domaine correct ;
- absence de retour vers HTTP ;
- négociation TLS correcte ;
- présence des en-têtes de sécurité ;
- authentification avant l’accès à Streamlit ;
- absence de contenu mixte.

---

## 22. Compléter la documentation d’exploitation

Mettre à jour :

```text
docs/CV_AGENT_INTEGRATION.md
```

La documentation finale doit contenir :

- le rôle du CV public général ;
- le rôle des CV ciblés privés ;
- la procédure d’initialisation ;
- l’utilisation d’un checkout existant ;
- les variables d’environnement ;
- l’adresse locale et le port Traefik ;
- l’adresse de production ;
- les commandes de démarrage, arrêt et logs ;
- les contrôles de sécurité ;
- les procédures de test ;
- l’obligation de rendre le dépôt source privé ;
- la sauvegarde et la restauration de `profile.db` ;
- la mise à jour sûre du dépôt de l’agent.

### Mise à jour sûre

```bash
git -C cv-agent status --short
git -C cv-agent pull --ff-only
```

Ne pas documenter comme procédure normale :

```bash
git reset --hard
git clean -fd
```

---

## 23. Ajouter une procédure de sauvegarde

Avant toute mise à jour importante :

```bash
mkdir -p backups/cv-agent
cp -a cv-agent/data/profile.db \
  "backups/cv-agent/profile-$(date +%Y%m%d-%H%M%S).db"
```

Le dossier de sauvegarde ne doit pas être commité.

Vérifier la restauration sur une copie de test avant toute restauration réelle.

Ne jamais remplacer la base réelle sans sauvegarde préalable.

---

## 24. Examiner l’image Docker

Construire :

```bash
docker compose \
  --env-file personal-cloud-infra/.env.local \
  -f personal-cloud-infra/docker-compose.yml \
  -f personal-cloud-infra/docker-compose.cv-agent.yml \
  --profile cv-agent \
  build cv-agent
```

Inspecter :

```bash
docker image ls
docker history gg-project-cv-agent
```

Vérifier que :

- aucune clé n’est intégrée dans une couche ;
- le projet privé n’est pas copié dans l’image ;
- le projet est monté au démarrage ;
- les caches `apt` et `pip` sont supprimés ;
- le conteneur n’est pas privilégié ;
- aucun port n’est exposé directement sur l’hôte ;
- les outils LaTeX nécessaires restent disponibles.

---

## 25. Auditer les journaux

Les logs ne doivent pas contenir :

- les clés LLM ;
- les tokens GitHub ;
- le contenu d’un fichier `.env` ;
- le contenu complet d’un CV privé sans nécessité ;
- des données personnelles inutiles ;
- des chemins contenant des secrets.

Tester :

```bash
bash scripts/cv-agent/manage.sh logs 2>&1 | \
grep -Ei 'api[_-]?key|token|secret|password'
```

Les noms de variables peuvent apparaître, jamais leurs valeurs.

---

## 26. Vérifier le comportement sans clé LLM

Le service doit pouvoir démarrer et présenter un message explicite si aucune clé n’est configurée.

Il ne doit pas :

- planter au chargement initial ;
- afficher une trace Python brute à l’utilisateur ;
- lancer des appels réseau en boucle ;
- écrire une clé vide dans un fichier suivi ;
- masquer totalement l’interface.

L’interface doit indiquer qu’un fournisseur et une clé doivent être configurés.

---

## 27. Vérifier les fournisseurs et modèles

Pour chaque fournisseur pris en charge :

- vérifier le nom de la variable de clé ;
- vérifier l’URL d’API ;
- vérifier le modèle par défaut ;
- vérifier la gestion des erreurs ;
- vérifier les limites de taille ;
- vérifier que la clé n’est jamais loguée.

Ne pas exiger toutes les clés pour démarrer. Les fournisseurs non utilisés doivent rester optionnels.

Ne pas conserver un identifiant de modèle qui n’est pas accepté par le fournisseur réellement utilisé.

---

## 28. Critères d’acceptation obligatoires

Le travail est terminé uniquement si tous les éléments suivants sont validés :

- [ ] La branche ne contient aucune modification non liée.
- [ ] La pull request est fusionnable.
- [ ] La CI complète est verte.
- [ ] Le service local démarre.
- [ ] `/admin/cv-agent` est réservé aux administrateurs.
- [ ] Le bouton ouvre l’URL locale exacte.
- [ ] Le service de production utilise HTTPS.
- [ ] L’accès direct au service est authentifié.
- [ ] Le dépôt source de l’agent est privé.
- [ ] Aucune clé réelle n’est commitée.
- [ ] Le conteneur lit la base existante.
- [ ] Le conteneur écrit avec le bon UID et le bon GID.
- [ ] Un CV AltaCV représentatif compile.
- [ ] Une candidature ciblée persiste après redémarrage.
- [ ] Le CV public ne change pas après une génération ciblée.
- [ ] Aucun endpoint de publication automatique n’a été ajouté.
- [ ] La documentation est complète.
- [ ] Une procédure de sauvegarde et de restauration est documentée.
- [ ] Le DNS est configuré avant toute annonce de déploiement.
- [ ] Le certificat HTTPS est valide.
- [ ] Les logs ne contiennent aucun secret.

---

## 29. Ordre recommandé

### Priorité 0 — Préserver l’existant

1. Vérifier l’état Git.
2. Vérifier les sous-modules.
3. Sauvegarder `profile.db`.
4. Rechercher les secrets suivis ou historiques.
5. Vérifier la visibilité privée du dépôt source.

### Priorité 1 — Validation locale

1. Valider le script Bash.
2. Valider les fichiers Compose.
3. Construire l’image.
4. Démarrer le service.
5. Corriger les permissions si nécessaire.
6. Tester l’accès local protégé.
7. Tester la compilation LaTeX.
8. Tester une candidature ciblée.
9. Vérifier la non-modification du CV public.
10. Tester la persistance après redémarrage.

### Priorité 2 — Frontend et CI

1. Renforcer les tests d’URL.
2. Tester la protection administrateur.
3. Lancer build, lint et tests frontend.
4. Lancer build, lint et tests API.
5. Vérifier tous les jobs de CI.

### Priorité 3 — Production

1. Configurer le DNS.
2. Vérifier le middleware d’authentification.
3. Démarrer le service de production.
4. Vérifier HTTPS et les en-têtes.
5. Tester la persistance.
6. Compléter la documentation.
7. Passer la pull request en prête uniquement lorsque les critères sont remplis.

---

## 30. Compte rendu final obligatoire

Le compte rendu doit contenir les sections suivantes.

### Modifications réalisées

Lister chaque fichier modifié et expliquer la raison de la modification.

### Tests exécutés

Pour chaque commande, indiquer uniquement l’un des résultats suivants :

```text
PASS
FAIL
NON EXÉCUTÉ
```

Ne jamais annoncer un test comme réussi s’il n’a pas été exécuté.

### État de la CI

Indiquer séparément :

```text
shared
api
front
```

### État du déploiement local

Indiquer :

- conteneur démarré ou non ;
- URL réellement testée ;
- authentification testée ou non ;
- génération de CV testée ou non ;
- compilation LaTeX testée ou non ;
- persistance testée ou non.

### État de la production

Indiquer :

- DNS configuré ou non ;
- HTTPS validé ou non ;
- authentification validée ou non ;
- service démarré ou non.

### Actions manuelles restantes

Lister uniquement les actions impossibles à effectuer automatiquement, par exemple :

- changement de visibilité du dépôt ;
- ajout ou rotation d’un secret ;
- création d’un enregistrement DNS ;
- ajout d’une clé LLM ;
- validation humaine de l’apparence d’un CV.

### Risques résiduels

Lister les risques encore présents sans les minimiser.

Ne jamais conclure que l’intégration est terminée lorsqu’un critère obligatoire reste non vérifié.
