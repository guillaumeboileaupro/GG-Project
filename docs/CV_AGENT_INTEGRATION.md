# Intégration privée de l’agent CV dans GG-Project

## Objectif

GG-Project contient une page privée permettant à Guillaume de :

1. échanger avec son agent CV personnel ;
2. faire mémoriser ses informations et corrections explicites ;
3. fournir une offre d’emploi ;
4. produire un CV ciblé dans le template LaTeX AltaCV connu par l’agent ;
5. produire une lettre de motivation ciblée ;
6. télécharger séparément le CV et la lettre au format PDF ;
7. préparer, vérifier puis appliquer une mise à jour du CV public général.

L’intégration est entièrement réalisée dans la stack existante de GG-Project :

- Angular et TypeScript pour l’interface ;
- NestJS et TypeScript pour l’API ;
- MongoDB pour la persistance ;
- LaTeX et `latexmk` pour produire les PDF.

Aucun code Python, service Streamlit, conteneur d’agent séparé, port supplémentaire ou sous-domaine supplémentaire n’est utilisé.

## Frontend

La page privée est :

```text
/admin/cv-agent
```

Elle est protégée par `AdminGuard`.

La page réutilise la charte visuelle déjà définie dans GG-Project :

- variables de thème existantes ;
- cartes d’administration existantes ;
- boutons, formulaires et messages d’état existants ;
- comportement responsive existant ;
- thème clair ou sombre choisi dans GG-Project.

Elle ne crée pas de nouvelle identité visuelle.

Les textes sont disponibles en français et en anglais et suivent la langue choisie dans GG-Project.

## Conversation privée

La conversation est enregistrée dans MongoDB dans :

```text
cv_agent_sessions
```

Chaque session est limitée au propriétaire par `userId`.

Les messages sont conservés sous la forme :

```text
role
content
createdAt
```

Le profil général et l’historique de conversation sont envoyés à l’agent pour les analyses et rédactions suivantes.

Une exigence d’une offre ne devient jamais automatiquement une compétence de Guillaume. L’agent doit uniquement utiliser les informations présentes dans le profil général ou explicitement communiquées dans la conversation.

## Génération d’une candidature

La génération exige un fournisseur configuré dans l’environnement privé de l’API :

```env
CV_AGENT_API_URL=
CV_AGENT_API_KEY=
CV_AGENT_MODEL=
```

Aucune clé réelle ne doit être commitée.

Le fournisseur reçoit :

- le profil CV général ;
- la conversation privée ;
- l’entreprise et le poste ;
- le texte complet de l’offre ;
- la langue demandée.

Il doit retourner un objet JSON strict contenant :

- l’analyse du match ;
- le contenu ciblé utilisé pour l’aperçu ;
- la lettre lisible ;
- le document LaTeX complet du CV ;
- le document LaTeX complet de la lettre.

Il n’existe pas de fallback silencieux vers un faux générateur déterministe. Une configuration absente ou une réponse invalide produit une erreur visible.

## Template du CV

Le CV généré utilise le template AltaCV que l’agent connaît grâce au corpus historique du dépôt `guillaumeboileaupro/CV`.

Le document retourné doit :

- utiliser `\documentclass{altacv}` ;
- être complet et autonome ;
- respecter la logique éditoriale des CV historiques ;
- rester lisible et tenir sur deux pages au maximum ;
- conserver les expériences en ordre chronologique inverse ;
- ne contenir aucun fait inventé ;
- ne dépendre d’aucun fichier externe au moment de la compilation.

GG-Project ne monte pas et n’exécute pas le dépôt Python `CV`. La connaissance du template relève du contexte de l’agent ; la production du document est effectuée par l’API TypeScript.

## Compilation et téléchargement

L’image du service API Node existant contient :

- `latexmk` ;
- les paquets LaTeX requis ;
- la classe AltaCV fournie par TeX Live.

La compilation est effectuée dans un répertoire temporaire isolé avec :

- délai maximal ;
- taille maximale du document ;
- taille maximale du PDF ;
- `-no-shell-escape` ;
- interdiction des commandes LaTeX permettant de lire, écrire ou inclure des fichiers arbitraires ;
- suppression du répertoire temporaire après compilation.

Routes de téléchargement :

```text
GET /cv-agent/:id/download/cv
GET /cv-agent/:id/download/letter
```

L’interface propose deux boutons distincts :

```text
Télécharger le CV
Télécharger la lettre
```

Les deux réponses sont des fichiers PDF envoyés en téléchargement.

## Candidatures privées

Les candidatures sont enregistrées dans :

```text
cv_applications
```

Chaque candidature contient notamment :

- l’offre ;
- l’analyse ;
- le contenu ciblé ;
- la lettre lisible ;
- le LaTeX du CV ;
- le LaTeX de la lettre ;
- le template utilisé ;
- le modèle utilisé ;
- le statut et les notes privées.

Chaque accès est filtré par `userId`.

## Mise à jour du CV public

Les pages publiques restent :

```text
/cv
/public/cv
```

Leur HTML, leur CSS, leur disposition et leur apparence ne sont pas modifiés par l’agent.

Le flux de mise à jour est séparé de la génération des candidatures :

1. Guillaume échange avec l’agent ou ajoute une instruction ;
2. l’agent prépare un profil général complet proposé ;
3. l’interface affiche un résumé des changements ;
4. Guillaume confirme explicitement avec `Appliquer au CV public` ;
5. l’API enregistre le profil avec le service CV existant.

Une candidature ciblée ne modifie jamais automatiquement le CV public.

Routes utilisées :

```text
POST /cv-agent/public-profile/propose
POST /cv-agent/public-profile/apply
```

## API privée

Toutes les routes utilisent :

```text
JwtAuthGuard
AdminOnlyGuard
```

Routes principales :

```text
GET    /cv-agent/session
POST   /cv-agent/chat
DELETE /cv-agent/session
GET    /cv-agent
POST   /cv-agent/generate
GET    /cv-agent/:id
PATCH  /cv-agent/:id
DELETE /cv-agent/:id
GET    /cv-agent/:id/download/cv
GET    /cv-agent/:id/download/letter
POST   /cv-agent/public-profile/propose
POST   /cv-agent/public-profile/apply
```

## Infrastructure

Aucun nouveau service n’est créé.

Le fichier :

```text
personal-cloud-infra/docker-compose.api-cv-agent.yml
```

ajoute uniquement les trois variables du fournisseur au service `api` existant.

Le nom historique `docker-compose.cv-agent.yml` est un lien de compatibilité utilisé par le script local ; il ne définit aucun service supplémentaire.

Les scripts de démarrage local et de production chargent cet override avec les fichiers Compose déjà utilisés par GG-Project.

## Vérifications effectuées

La CI monorepo vérifie actuellement :

- le build, le lint et les tests du module partagé ;
- le build, le lint et les tests de l’API ;
- le build, le lint et les tests du frontend.

La couverture minimale de 95 % sur les lignes, fonctions, branches et instructions reste un critère obligatoire. Elle doit être mesurée et rendue bloquante dans la CI avant que la PR soit considérée terminée.

## Vérifications manuelles restantes

Avant fusion :

1. configurer les trois variables du fournisseur sans les commiter ;
2. démarrer GG-Project ;
3. échanger avec l’agent ;
4. générer un CV et une lettre ;
5. télécharger et ouvrir les deux PDF ;
6. vérifier que le CV utilise bien le template AltaCV attendu ;
7. préparer une proposition de mise à jour publique ;
8. vérifier le résumé avant validation ;
9. appliquer la proposition ;
10. vérifier que les informations publiques ont changé sans modification de l’apparence de `/cv` et `/public/cv`.
