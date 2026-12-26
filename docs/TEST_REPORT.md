# Rapport de tests de GG-Project

Qualification du 23 au 25 décembre 2026. Ce rapport ne reprend que des résultats observés. Une commande non exécutée est marquée **NOT RUN**.

Révisions testées : GG-API `1ce3aa3`, GG-Front `552bc45`, GG-Shared `10e44f5`, GG-Infra `fc45269` (pointeurs de `main` après GG-Project#33).

## 1. Suites unitaires (clone public neuf, Node 20.20.0)

Rejeu local des étapes de la CI sur un clone récursif anonyme, avec une mémoire plafonnée à 5 Go et Chrome for Testing 159.

| Composant | Commandes | Résultat |
| --- | --- | --- |
| Racine | audit de typage, contrôle du lanceur local | OK : aucun `any` interdit, 109 constats non bloquants ; lanceur 18/18 (après GG-Project#32) |
| GG-Shared | `npm ci`, `build`, `lint`, `test` | OK : 5/5 |
| GG-API | `npm ci`, `build`, `lint`, `test:cov` | OK : 56 suites, 513/513 tests en 297 s ; contrôle ciblé du CV Agent OK |
| GG-Front | `npm ci`, `build`, `lint`, Karma | OK : 504/504 ; contrôle ciblé du CV Agent OK |
| GG-AI | — | **NOT RUN** : aucun test ni aucune CI n'existe |
| GG-Front e2e (Playwright) | — | **NOT RUN** : exige un serveur de développement en marche |

## 2. Intégration (test de pile Compose)

Le workflow `Compose smoke test` (`scripts/testing/compose-smoke/`, GG-Project#33) lance le graphe de production sous le projet dédié `gg-project-demo`. Il utilise des secrets synthétiques aléatoires, désactive ACME et place Traefik sur `127.0.0.1:18080/18443` avec un certificat auto-signé valable un jour. Les volumes de test sont supprimés à la fin.

| Phase | Contrôles | Résultat (CI, GG-Project `48a71ec`) |
| --- | --- | --- |
| Démarrage | redirection HTTPS, front et `/login` servis, `/health`, route protégée 401, inscription en attente d'approbation, refus avant approbation, doublon 409, activation, connexion, jeton sans *refresh token* dans le corps, `/auth/me`, jeton invalide 401, mauvais mot de passe 401, origine étrangère 403, en-têtes HSTS, nosniff et CSP | 22/22 |
| Après redémarrage de l'API | connexion, compte conservé | 2/2 |
| Après arrêt et redémarrage de la pile | connexion, compte conservé | 2/2 |

Total : **26/26**. Le test a mis en évidence six défauts d'infrastructure, tous corrigés par GG-Infra#7 à #12 (voir `docs/INSTALLATION.md` et `docs/ARCHITECTURE.md`).

Hors du périmètre du test : image PWA, APK Android, GG-AI, Mailu, et les fournisseurs externes (Google, LinkedIn, météo). Voir `docs/FUNCTIONAL_MATRIX.md`.

## 3. Couverture

Mesures du 24 décembre 2026. Aucun seuil n'a été abaissé ni aucun fichier exclu.

| Composant | Statements | Branches | Functions | Remarque |
| --- | --- | --- | --- | --- |
| GG-API | 44,55 % (5 291/11 876) | 38,08 % | 43,08 % | 129 fichiers mesurés, dont 73 à 0 % |
| GG-Front | 98,80 % | 95,15 % | 99,25 % | Sur les 68 fichiers chargés par les specs seulement ; 61 fichiers sur 129 (environ 16 900 lignes) ne sont jamais instrumentés |
| GG-Shared | 100 % | — | — | Le JavaScript d'exécution |
| GG-AI | — | — | — | Aucun test |

L'objectif historique de 95 % **n'est pas atteint**. Le seul seuil bloquant est le contrôle ciblé du CV Agent (95 % sur 6 fichiers). Aucun seuil global n'a jamais existé dans l'historique.

Plus gros écarts côté API, en statements non couverts :

| Module | Couverture | Statements non couverts |
| --- | --- | --- |
| cv | 1,4 % | 2 038 |
| mail | 11,3 % | 989 |
| photos | 24,5 % | 600 |
| notes | 25,9 % | 398 |
| admin | 51,2 % | 343 |
| contacts | 0 % | 328 |
| calendar | 0 % | 323 |

## 4. CI GitHub Actions

| Workflow | Jobs | Dernier état connu |
| --- | --- | --- |
| Monorepo CI | shared, api, front | Vert sur `48a71ec`, `971881d` et sur les PR #34 à #36. Rouge sur `98bd986` et `e641f76` : dépassement mémoire intermittent de `nest build`, pic mesuré à 2,2 Go de RSS pour une limite par défaut d'environ 2 Go. Corrigé par GG-Project#37 ; vert sur `30a229a` et `abd1192` |
| CV Agent API CI | cv-agent-api | Vert |
| Compose smoke test | smoke | Vert sur `48a71ec` ; déclenché seulement quand l'un des chemins concernés change |

## 5. Limites de l'environnement local

- **Réseau.** IPv6 est résolu mais sans route. Avec le *happy eyeballs* de Node 20, npm et Google Fonts échouent en ETIMEDOUT. Le contournement `NODE_OPTIONS=--no-network-family-autoselection` n'a été utilisé que localement.
- **Mémoire.** Un build Angular non plafonné a provoqué un redémarrage de l'hôte. Depuis, tous les builds sont plafonnés.
