# Intégration privée de l’agent CV

## Séparation fonctionnelle

GG-Project conserve deux usages strictement séparés :

- la page publique `/cv` présente le profil professionnel général ;
- l’agent CV analyse des offres et produit des candidatures ciblées dans un service privé.

Le service de l’agent ne publie pas automatiquement un CV ciblé dans la page publique. Il n’a pas de route vers l’API CV de GG-Project et utilise directement son propre dossier de travail.

## Emplacement local

Le checkout de l’agent est placé par défaut dans :

```text
GG-Project/cv-agent/
```

Ce dossier est ignoré par le dépôt racine. Il conserve notamment :

- le corpus des CV historiques ;
- `data/profile.db` et les autres données locales ;
- les candidatures et aperçus ;
- le dépôt Git de l’agent.

Un checkout existant peut être utilisé sans copie en définissant un chemin absolu :

```bash
export CV_AGENT_SOURCE_DIR=/chemin/vers/le/projet/CV
```

## Confidentialité du dépôt source

Le service web est protégé, mais la confidentialité du code dépend aussi de la visibilité du dépôt Git source. Avant le déploiement, le dépôt `guillaumeboileaupro/CV` doit être privé ou remplacé par un dépôt privé équivalent.

Le clone par défaut utilise l’alias SSH local :

```text
git@github-ggproject:guillaumeboileaupro/CV.git
```

Une autre URL privée peut être fournie :

```bash
export CV_AGENT_GIT_URL=git@github.com:guillaumeboileaupro/CV.git
```

## Initialisation

Depuis la racine de GG-Project :

```bash
bash scripts/cv-agent/manage.sh init
```

Si le projet de l’agent existe déjà ailleurs, ne pas le recloner. Définir plutôt `CV_AGENT_SOURCE_DIR` avant les commandes de démarrage.

## Configuration

Ajouter les variables nécessaires dans le fichier d’environnement déjà utilisé par l’infrastructure :

```env
CV_AGENT_PROVIDER=gemini
CV_AGENT_MODEL=gemini-3.5-flash
GEMINI_API_KEY=
GROQ_API_KEY=
OPENROUTER_API_KEY=
CEREBRAS_API_KEY=
MISTRAL_API_KEY=
GITHUB_MODELS_TOKEN=
OPENAI_API_KEY=
```

Aucune clé réelle ne doit être commitée.

Variables optionnelles :

```env
CV_AGENT_SOURCE_DIR=/chemin/absolu/vers/CV
CV_AGENT_MEMORY_LIMIT=2g
CV_AGENT_CPU_LIMIT=2.0
CV_AGENT_UID=1000
CV_AGENT_GID=1000
CV_AGENT_MIDDLEWARE=traefik-auth@file
```

Le script renseigne automatiquement l’UID et le GID courants lorsqu’ils ne sont pas définis. Les fichiers générés restent ainsi modifiables par l’utilisateur hôte.

## Démarrage local

La stack principale reste inchangée : l’agent est un service optionnel et n’est pas lancé par `make up`.

Après le démarrage normal de GG-Project :

```bash
bash scripts/cv-agent/manage.sh up
```

Avec le port Traefik local par défaut, l’adresse est :

```text
http://cv-agent.localhost:8088
```

Lorsque GG-Project utilise un autre port Traefik, la page d’administration reprend automatiquement le port du domaine local courant.

Commandes utiles :

```bash
bash scripts/cv-agent/manage.sh logs
bash scripts/cv-agent/manage.sh down
```

## Production

Le service est publié sur :

```text
https://cv-agent.<DOMAIN_BASE>
```

Il utilise HTTPS et le middleware Traefik `traefik-auth@file` par défaut. Le DNS du sous-domaine doit pointer vers le même serveur que GG-Project.

Démarrage :

```bash
bash scripts/cv-agent/manage.sh up-prod
```

Arrêt et logs :

```bash
bash scripts/cv-agent/manage.sh down-prod
bash scripts/cv-agent/manage.sh logs-prod
```

## Accès depuis GG-Project

Le frontend ajoute une page réservée aux administrateurs :

```text
/admin/cv-agent
```

Cette page rappelle la séparation entre le CV général et les candidatures ciblées, puis ouvre le service privé dans un nouvel onglet.

## Vérifications minimales

Avant déploiement :

```bash
bash -n scripts/cv-agent/manage.sh
docker compose \
  --env-file personal-cloud-infra/.env \
  -f personal-cloud-infra/docker-compose.yml \
  -f personal-cloud-infra/docker-compose.cv-agent.yml \
  config
git -C cv-agent status --short
```

Vérifier aussi :

- que le dépôt source de l’agent est privé ;
- que `traefik-auth@file` est configuré ;
- qu’aucune clé n’est suivie par Git ;
- que `/cv` affiche toujours le profil général ;
- qu’un CV ciblé reste uniquement dans le dossier de l’agent.
