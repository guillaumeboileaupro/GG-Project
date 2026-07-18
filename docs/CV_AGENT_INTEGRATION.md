# Intégration privée de l’agent CV dans GG-Project

## Objectif

GG-Project fournit une page privée permettant à Guillaume de :

1. échanger avec l’agent du dépôt `CV` ;
2. analyser une offre avec sa mémoire privée ;
3. répondre uniquement aux questions utiles au match ;
4. faire recalculer le match après ses réponses ;
5. valider explicitement la génération ;
6. télécharger séparément le CV et la lettre au format PDF ;
7. demander une révision factuelle des documents ;
8. préparer puis confirmer une mise à jour du CV public général.

Les pages publiques `/cv` et `/public/cv` conservent leur structure, leur CSS et leur apparence existants.

## Deux dépôts, deux responsabilités

### `GG-Project`

GG-Project conserve uniquement les responsabilités propres à l’application web :

- interface Angular privée ;
- thème, responsive et i18n existants ;
- authentification JWT et contrôle administrateur ;
- suivi des candidatures, statuts et notes privées dans MongoDB ;
- confirmation avant mise à jour du CV public ;
- proxy authentifié pour les téléchargements.

### `CV`

Le sous-module `cv-agent`, issu du dépôt `guillaumeboileaupro/CV`, reste l’unique moteur de candidature :

- mémoire privée SQLite `data/profile.db` ;
- registre multi-provider `job_agent/llm_provider.py` ;
- analyse du match ;
- questions déterministes et questions LLM utiles ;
- mémorisation des réponses factuelles ;
- contrôle factuel du brouillon ;
- renderer Python du template `templates/cv/altacv.tex` ;
- compilation LaTeX et production des PDF.

GG-Project ne recopie pas ce moteur en TypeScript.

## Règle essentielle de génération

Le LLM ne produit jamais le fichier LaTeX final.

Le flux correct est :

1. le LLM retourne un objet structuré `ApplicationDraft` ;
2. le contrôle factuel du dépôt `CV` vérifie le brouillon ;
3. le renderer Python injecte les champs autorisés dans le template AltaCV verrouillé ;
4. le pipeline existant compile le CV et la lettre ;
5. GG-Project télécharge les PDF générés.

NestJS ne contient plus de générateur LLM direct ni de compilateur LaTeX.

## Flux utilisateur

### 1. Choix du modèle

La page privée charge le registre réel du dépôt `CV` :

```text
GET /cv-agent/models
```

L’interface indique les modèles disponibles et si leur clé est configurée.

### 2. Conversation

```text
GET    /cv-agent/session
POST   /cv-agent/chat
DELETE /cv-agent/session
```

La conversation est conservée dans la mémoire SQLite du dépôt `CV`. Une erreur du fournisseur ne doit pas enregistrer le message utilisateur comme s’il avait été traité.

### 3. Analyse de l’offre

```text
POST /cv-agent/analyze
```

Cette étape :

- parse l’offre ;
- compare l’offre au profil et aux faits mémorisés ;
- calcule le match ;
- retourne les forces, écarts, bloqueurs et questions utiles ;
- crée une candidature locale en état `draft`.

Aucun CV ni lettre n’est produit à cette étape.

### 4. Réponses et recalcul

```text
POST /cv-agent/:id/answers
```

Les réponses explicites de Guillaume sont mémorisées par le dépôt `CV`, puis le match est recalculé. Une exigence de l’offre n’est jamais transformée automatiquement en compétence.

### 5. Validation et génération

```text
POST /cv-agent/:id/generate
```

La page demande une confirmation humaine. L’API interne du dépôt `CV` exige également `confirmed=true` avant toute génération.

### 6. Révision

```text
POST /cv-agent/:id/revise
```

Une instruction de révision passe par le même contrôle factuel, puis les documents sont rendus et recompilés par le dépôt `CV`.

### 7. Téléchargements

```text
GET /cv-agent/:id/download/cv
GET /cv-agent/:id/download/letter
```

Deux boutons distincts sont affichés :

```text
Télécharger le CV
Télécharger la lettre
```

## Mise à jour du CV public

La mise à jour publique reste séparée d’une candidature ciblée :

```text
POST /cv-agent/public-profile/propose
POST /cv-agent/public-profile/apply
```

Le flux est :

1. l’agent prépare un profil complet proposé ;
2. l’interface affiche un résumé des modifications ;
3. Guillaume confirme explicitement ;
4. le service CV existant de GG-Project enregistre les nouvelles données.

La génération d’une candidature ne modifie jamais automatiquement le CV public.

## Connexion privée entre les services

Le backend NestJS communique avec le service du dépôt `CV` par le réseau Docker interne :

```env
CV_AGENT_SERVICE_URL=http://cv-agent:8090
CV_AGENT_INTERNAL_TOKEN=<valeur aléatoire longue>
```

L’API interne exige l’en-tête :

```text
x-cv-agent-token
```

Le service `cv-agent` :

- n’expose aucun port sur l’hôte ;
- est accessible uniquement par le réseau Docker de l’API ;
- est lancé sous un utilisateur non privilégié ;
- ne reçoit aucune requête directe du frontend.

## Configuration des providers

La configuration suit exactement le registre du dépôt `CV` :

```env
CV_AGENT_PROVIDER=gemini
CV_AGENT_MODEL=gemini-3.5-flash
GEMINI_API_KEY=
```

Providers également disponibles :

```env
GROQ_API_KEY=
OPENROUTER_API_KEY=
CEREBRAS_API_KEY=
MISTRAL_API_KEY=
GITHUB_MODELS_TOKEN=
OPENAI_API_KEY=
```

Il n’existe plus de variables génériques `CV_AGENT_API_URL` ou `CV_AGENT_API_KEY` dans GG-Project.

Les clés provider sont transmises uniquement au conteneur du dépôt `CV`, jamais au frontend ni au backend NestJS.

## Docker et caractère optionnel

Le service est derrière le profil :

```text
cv-agent
```

Il n’est pas lancé par défaut avec le cœur de GG-Project.

En local, il rejoint le réseau `local`. En production, il rejoint le réseau `internal`.

## Validations automatisées

Les workflows dédiés vérifient :

- tests Python et compilation des sources du dépôt `CV` ;
- build et tests ciblés du module NestJS ;
- tests Angular et seuil de couverture du frontend ;
- syntaxe des scripts de démarrage ;
- fusion Compose locale et production.

## Validation manuelle restante

Avant fusion, il reste à effectuer avec une vraie clé provider non commitée :

1. démarrer le profil `cv-agent` ;
2. analyser une vraie offre ;
3. répondre à une question utile ;
4. confirmer la génération ;
5. ouvrir le CV PDF AltaCV ;
6. ouvrir la lettre PDF ;
7. demander une révision ;
8. vérifier le nouveau PDF ;
9. proposer puis appliquer une mise à jour publique ;
10. vérifier que l’apparence des pages publiques est strictement inchangée.
