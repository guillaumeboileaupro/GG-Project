# Installation de GG-Project

Guide pour installer, construire et tester GG-Project depuis le dépôt public. Vue d'ensemble : [`ARCHITECTURE.md`](ARCHITECTURE.md).

Chaque procédure indique son niveau de preuve au 2026-12-24 (`main` 48a71ec) :

| Procédure | Statut |
| --- | --- |
| Clone public récursif | **VÉRIFIÉ** (clone anonyme neuf) |
| Construction et tests sans Docker | **VÉRIFIÉ** en local (Node 20.20) et en CI |
| Test de pile Compose | **CI PASS** (26/26) ; exécution locale complète non réalisée |
| Démonstrateur (`demo-up.sh`) avec ACME | **NON EXÉCUTÉ** ; mêmes fichiers Compose que le test de pile |
| Pile locale de développement (`make up`) | **NON EXÉCUTÉ** ; modèle d'environnement incomplet |
| Production (`make up-prod`) | **NON EXÉCUTÉ** ; réservé au propriétaire |

## 1. Prérequis

- Git.
- Node.js 20 et npm (version utilisée par la CI).
- Docker Engine exposant l'API 1.40 ou plus (Docker 19.03+). Vérifié avec Docker 29.9.3 et sur les exécuteurs GitHub.
- Docker Compose v2.24.4 ou plus (le test de pile utilise la balise `!override`).
- Python 3 et `openssl` pour le test de pile ; `ripgrep` pour l'audit des types ; un Chrome ou Chromium sans interface pour les tests Karma du front.
- Mémoire : la construction de production d'Angular a réussi dans un constructeur Docker limité à 3 Go. Sur une machine déjà chargée, limiter la mémoire du constructeur plutôt que construire sans limite.

## 2. Cloner

```bash
git clone --recurse-submodules https://github.com/guillaumeboileaupro/GG-Project.git
cd GG-Project
```

`GG-API`, `GG-Front`, `GG-Shared` et `GG-Infra` sont des sous-modules publics, extraits sur les commits épinglés par le dépôt racine. Aucun jeton n'est nécessaire.

## 3. Construire et tester sans Docker

Mêmes étapes que la CI. GG-Shared se construit en premier, car GG-API et GG-Front consomment son répertoire `dist/`.

```bash
# Contrats partagés
(cd GG-Shared && npm ci && npm run build && npm run lint && npm test)

# API
(cd GG-API && npm ci && npm run build && npm run lint && npm run test:cov -- --maxWorkers=2)

# Front (CHROME_BIN doit désigner un Chrome sans interface)
(cd GG-Front && npm ci && npm run build && npm run lint && npm run test:cv-agent:coverage)

# Contrôles racine
make type-audit-ci
make test-local-launcher
```

Résultats de référence (clone neuf, Node 20.20) : Shared 5/5 ; API 56 suites et 513 tests ; front 504 tests Karma ; seuils ciblés de 95 % atteints.

## 4. Lancer le test de pile Compose

```bash
bash scripts/testing/compose-smoke/run.sh
```

Ce script construit les images, démarre la pile du démonstrateur sous le projet dédié `gg-project-demo`, exécute 26 contrôles (front, santé, inscription, connexion, origine, en-têtes, persistance après redémarrage), puis supprime ses conteneurs, réseaux et volumes. Il génère ses secrets aléatoires et un certificat auto-signé d'un jour, et n'ouvre que `127.0.0.1:18080` et `127.0.0.1:18443`.

Il refuse de démarrer si des volumes `gg-project-demo_*` existent déjà : il ne touche jamais à d'autres données.

## 5. Démonstrateur public

Suivre [`GG-Infra/DEMO.md`](../GG-Infra/DEMO.md) : copier `GG-Infra/.env.demo.example` en `.env.demo`, remplacer chaque `CHANGE_ME`, valider, puis lancer `bash scripts/demo-up.sh`. Le script crée les réseaux et volumes externes du démonstrateur avant de démarrer.

Il faut un nom de domaine public pointant vers la machine et les ports 80 et 443 ouverts pour qu'ACME obtienne les certificats. L'API refuse en production toute URL contenant `localhost`.

## 6. Pile locale de développement

`make up` lance `scripts/docker/local_up.sh` avec `GG-Infra/docker-compose.local.yml` et `GG-Infra/.env.local` (à défaut `GG-Infra/.env`).

Lacune connue : `GG-Infra/.env.local.example` ne contient qu'une variable. Les variables nécessaires sont décrites dans la section « Required env vars » du [`README.md`](../README.md), mais aucun modèle complet n'est fourni et cette procédure n'a pas été rejouée lors de la qualification.

## 7. Dépannage

- **`client version 1.24 is too old`** dans les journaux de Traefik : image Traefik antérieure à la correction de GG-Infra#11. Mettre à jour GG-Infra (Traefik v3.8.3).
- **API `unhealthy` en production** alors que Nest a démarré : sonde de santé antérieure à GG-Infra#10.
- **Pages du front en 500** (« rewrite or internal redirection cycle ») : configuration nginx antérieure à GG-Infra#12. Reconstruire l'image du front.
- **`network ... declared as external, but could not be found`** : démarrer par `scripts/demo-up.sh` ou `scripts/docker/prod_up.sh`, qui créent les ressources externes.
- **Téléchargements interrompus pendant les constructions** (`ETIMEDOUT` sur npm ou Google Fonts) sur un réseau où l'IPv6 est résolu sans route : Node 20 abandonne l'IPv4 après 250 ms. Pour les commandes `npm` lancées sur l'hôte, `NODE_OPTIONS=--no-network-family-autoselection` contourne le problème ; les constructions Docker restent sensibles à la qualité du réseau.
- **Images locales anciennes** : après une mise à jour de GG-Infra, reconstruire les images (`docker compose build`) ; une image du front construite avant GG-Infra#12 sert des pages en erreur.
