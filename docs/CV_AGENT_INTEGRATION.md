# Intégration privée de l’agent CV dans GG-Project

## Objectif

GG-Project fournit une page privée permettant à Guillaume de :

1. dialoguer avec son agent CV personnel ;
2. analyser une offre avec l’ensemble de son profil privé ;
3. répondre uniquement aux questions utiles au positionnement ;
4. recalculer l’analyse après ses réponses ;
5. confirmer explicitement la génération ;
6. télécharger séparément le CV AltaCV et la lettre au format PDF ;
7. demander une révision contrôlée ;
8. préparer puis confirmer une mise à jour du CV public général.

Les pages publiques `/cv` et `/public/cv` conservent leur structure, leur CSS et leur apparence existants.

## Architecture TypeScript uniquement

L’agent est entièrement intégré dans la stack existante de GG-Project :

- Angular et TypeScript pour l’interface privée ;
- NestJS et TypeScript pour l’orchestration et les appels LLM ;
- MongoDB pour la conversation, les réponses et le suivi des candidatures ;
- renderer AltaCV déterministe en TypeScript ;
- `latexmk` dans l’image Node pour produire les PDF.

Il n’existe aucun sous-module d’exécution `CV`, aucun service FastAPI, aucun runtime Python, aucun conteneur supplémentaire et aucun port dédié à l’agent.

Le dépôt `guillaumeboileaupro/CV` a uniquement servi de référence pour porter :

- le registre multi-provider ;
- les règles anti-invention ;
- le parcours analyse, questions, validation et génération ;
- le style et l’ordre des sections du template AltaCV ;
- la structure réelle des CV récents rangés sous `applications/<entreprise>/<poste>/`.

## Règle essentielle de génération

Le LLM ne produit jamais le fichier LaTeX final.

Le flux est :

1. NestJS transmet au provider un profil factuel, la conversation, l’offre et les réponses explicites ;
2. le provider retourne un objet JSON structuré ;
3. un second appel contrôle les affirmations et retourne un brouillon corrigé complet ;
4. le backend valide les `sourceId`, les nombres de sections et les contenus interdits ;
5. le renderer TypeScript échappe toutes les valeurs et les injecte dans un template AltaCV verrouillé ;
6. `latexmk` compile le document sans `shell-escape` dans un répertoire temporaire ;
7. le PDF est renvoyé par la route authentifiée.

Le modèle ne peut donc ni écrire une commande LaTeX, ni modifier la structure du template, ni lire un fichier du serveur.

## Registre des providers

Le registre TypeScript reprend les options documentées dans le dépôt `CV` :

- Gemini ;
- Groq ;
- OpenRouter ;
- Cerebras ;
- Mistral ;
- GitHub Models ;
- OpenAI.

La sélection utilise :

```text
CV_AGENT_PROVIDER
CV_AGENT_MODEL
```

Chaque provider utilise uniquement sa variable propre :

```text
GEMINI_API_KEY
GROQ_API_KEY
OPENROUTER_API_KEY
CEREBRAS_API_KEY
MISTRAL_API_KEY
GITHUB_MODELS_TOKEN
OPENAI_API_KEY
```

Il n’existe pas de connexion générique fondée sur `CV_AGENT_API_URL` ou `CV_AGENT_API_KEY`.

Les clés sont transmises au conteneur Node `api` par l’override `GG-Infra/docker-compose.api-cv-agent.yml`. Elles ne sont jamais envoyées au frontend.

Aucun faux générateur local n’est utilisé lorsqu’un provider est absent ou en erreur.

## Mémoire privée

MongoDB conserve :

- `cv_agent_sessions` : conversation et proposition publique en attente ;
- `cv_applications` : offre, analyse, réponses, brouillon structuré, sources LaTeX, statut et notes.

Une erreur du provider ne sauvegarde pas le message utilisateur comme s’il avait été traité.

Les réponses aux questions sont fusionnées par identifiant ou par texte de question, puis l’analyse est recalculée. Une nouvelle réponse invalide les anciens documents générés.

## Flux utilisateur et routes

### Modèles

```text
GET /cv-agent/models
```

La page indique les modèles disponibles et si leur clé est configurée.

### Conversation

```text
GET    /cv-agent/session
POST   /cv-agent/chat
DELETE /cv-agent/session
```

### Analyse de l’offre

```text
POST /cv-agent/analyze
```

Cette étape retourne le match, les forces, les écarts, les recommandations et les questions utiles. Aucun document n’est produit.

### Réponses et recalcul

```text
POST /cv-agent/:id/answers
```

Les réponses factuelles sont mémorisées et l’analyse est recalculée avec l’ensemble du profil.

### Validation et génération

```text
POST /cv-agent/:id/generate
```

La confirmation est demandée dans l’interface avant cet appel. Le backend génère le brouillon structuré, effectue le contrôle factuel et prépare les sources LaTeX déterministes.

### Révision

```text
POST /cv-agent/:id/revise
```

La révision reçoit le brouillon précédent, applique l’instruction, effectue un nouveau contrôle factuel et remplace les documents préparés.

### Téléchargements

```text
GET /cv-agent/:id/download/cv
GET /cv-agent/:id/download/letter
```

La compilation est effectuée au téléchargement à partir des sources produites exclusivement par le renderer TypeScript.

## Sécurité LaTeX

La compilation :

- utilise `execFile` et non un shell ;
- appelle `latexmk` avec `-no-shell-escape` ;
- limite la durée, la taille de la source, la sortie et le buffer ;
- utilise un répertoire temporaire isolé ;
- force des politiques restrictives `openin_any` et `openout_any` ;
- supprime toujours le répertoire temporaire ;
- refuse notamment `write18`, `input`, `include`, `openin`, `openout`, `read`, `write`, `directlua` et `special`.

## Template AltaCV

Le renderer TypeScript conserve les caractéristiques de la référence :

- `altacv` en A4, 8 pt ;
- palette et typographies du template existant ;
- deux colonnes avec un ratio de `0.64` ;
- ordre verrouillé des sections ;
- expériences reliées aux sources du profil ;
- sections Profile, Target Role Fit, Languages, Education, Professional Training, Projects et Compétences clés ;
- libellé employeur `CNES` pour l’expérience concernée ;
- aucune photo ni dépendance vers un fichier externe.

## Compatibilité avec les CV historiques du dépôt CV

Les CV historiques importés depuis `guillaumeboileaupro/CV` peuvent utiliser les libellés anglais du premier template ou les libellés français des versions récentes.

L’analyse du corpus doit accepter au minimum les variantes suivantes :

- `Experience` ou `Expérience` ;
- `Profile` ou `Profil` ;
- `Target Role Fit` ou `Adéquation au poste` ;
- `Projects`, `Projets` ou `Projets principaux` ;
- `Compétences clés`.

Cette compatibilité évite que les CV récents comme `applications/capgemini/ingenieur-ivvq-logiciel` soient ignorés par l’agent uniquement parce que leurs sections ont été francisées.

## Mise à jour du CV public

```text
POST /cv-agent/public-profile/propose
POST /cv-agent/public-profile/apply
```

Le flux reste séparé des candidatures ciblées :

1. l’agent prépare une proposition structurée ;
2. l’interface affiche son résumé ;
3. Guillaume confirme explicitement ;
4. le service CV existant enregistre le profil.

Une candidature ciblée ne modifie jamais automatiquement le CV public.

## Validations automatisées

Les validations comprennent :

- compilation NestJS ;
- tests Jest du registre provider, du générateur, du contrôle factuel, du renderer, de LaTeX, du contrôleur et de l’orchestration ;
- seuil ciblé de 95 % pour lignes, fonctions, branches et instructions ;
- build, lint et tests du frontend Angular ;
- seuil ciblé de 95 % pour le frontend de l’agent ;
- tests généraux du monorepo.

## Validation manuelle restante

Avant fusion, il reste à effectuer avec une vraie clé provider non commitée :

1. analyser une vraie offre ;
2. répondre à une question utile ;
3. confirmer la génération ;
4. télécharger et ouvrir le CV AltaCV ;
5. télécharger et ouvrir la lettre ;
6. demander une révision et ouvrir le nouveau PDF ;
7. proposer puis appliquer une mise à jour publique ;
8. vérifier que l’apparence des pages publiques est strictement inchangée.
