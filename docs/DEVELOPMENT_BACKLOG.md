# Backlog de développement de GG-Project

Établi le 25 décembre 2026 à l'issue de la qualification T01 à T15. Ce backlog classe les travaux identifiés ; il n'en lance aucun. Le détail fonctionnel reste dans les documents existants, sans être recopié ici :

- `TODO_SPEC_DEV.md` : roadmap v0.1 à v1.0 ;
- `TODO_GG_PROJECT_SETTINGS_SHARES_NOTES.md` : écarts Settings, Shares et Notes ;
- `docs/FUNCTIONAL_MATRIX.md` : niveau de preuve de chaque fonction.

## Calibrage des estimations

Les seules durées observées sur ce projet viennent de la mission de qualification (voir `TODO.md`) :

| Type de travail observé | Durée réelle |
| --- | --- |
| Correction d'infrastructure ciblée, une PR | 5 à 20 min (GG-Infra#7 à #12) |
| Correction de CI ciblée | 10 à 20 min (GG-Project#25, #32, #37) |
| Document de synthèse vérifié | environ 45 min à 1 h |
| Nouveau test d'intégration Compose | environ 2 h, avec les correctifs d'infrastructure qu'il a révélés |

Aucune fonctionnalité ni aucune suite de tests unitaires n'a été écrite pendant la mission. Les estimations correspondantes sont donc **non calibrées** et le restent jusqu'au premier lot réel.

## P0 : actions du propriétaire (hors code)

| ID | Action | Dépendances | Estimation |
| --- | --- | --- | --- |
| B-OWN-01 | Faire tourner le secret client Google OAuth, puis revalider connexion, contacts et Gmail | — | non calibrée |
| B-OWN-02 | Faire tourner les autres identifiants encore en service (voir `docs/SECURITY_PUBLICATION_AUDIT.md`) | — | non calibrée |
| B-OWN-03 | Activer secret scanning et push protection sur les cinq dépôts | — | moins de 10 min (cinq réglages) |
| B-OWN-04 | Décider de la purge de l'historique de GG-Project et saisir GitHub Support pour les anciennes références de PR | — | non calibrée |
| B-OWN-05 | Évaluation RGPD | B-OWN-04 | non calibrée |
| B-OWN-06 | Séparer les secrets de production et du poste local | B-OWN-02 | non calibrée |
| B-OWN-07 | Choisir entre `AGENT.md` et `AGENT_GG_PROJECT_UPDATED.md` | — | fait le 2026-12-26 : `AGENT.md` conservé et complété du contenu propre au doublon, qui est supprimé |
| B-OWN-08 | Décider du sort de `GG-API/src/acl/` | — | fait le 2026-12-26 : module et `AuthorizationService` supprimés |

## P1 : fiabilité et sécurité techniques

| ID | Travail | Dépendances | Estimation |
| --- | --- | --- | --- |
| B-CI-01 | Tas de 4 Go pour `nest build`, contre des échecs intermittents sur `main` (GG-Project#37) | — | fait, fusionné en `30a229a` |
| B-SEC-01 | Rotation de `SESSION_SECRET` et `GOOGLE_TOKEN_ENCRYPTION_SALT` avec une migration de rechiffrement (coffre, MFA, identifiants de courriel, jetons Google) | B-OWN-02 | non calibrée |
| B-SEC-02 | Migrer vers Angular 20 ou plus (vulnérabilités directes signalées par `npm audit`) | — | non calibrée |
| B-SEC-03 | Faire passer Traefik par `docker-socket-proxy` au lieu du socket Docker monté directement | — | 20 à 40 min, plus le rejeu du test de pile |
| B-SEC-04 | Fiabiliser `npm audit` côté API (résultats instables) et l'intégrer à la CI de façon non bloquante | — | 10 à 20 min |
| B-INF-01 | nginx : répondre 404 pour une ressource statique absente au lieu de `index.html` | — | 10 à 20 min |
| B-INF-02 | Construire et tester l'image PWA (`front.pwa.Dockerfile`, corrigé mais jamais construit) | — | 20 à 40 min |
| B-INF-03 | Mettre à jour le README de GG-Infra (il décrit encore un GG-Shared privé en `git+ssh` et des dépôts côte à côte) | — | 30 à 45 min |
| B-INF-04 | Configuration TLS Traefik : retirer `PreferServerCipherSuites`, signalée sans effet | — | 10 min, plus le test de pile |

## P2 : couverture (objectif historique de 95 %)

Ne jamais abaisser un seuil ni exclure un fichier. Ordre proposé, par rendement :

| ID | Travail | Dépendances | Estimation |
| --- | --- | --- | --- |
| B-COV-01 | Front : charger tous les fichiers de `src` dans la mesure Karma, pour connaître la couverture réelle | — | non calibrée |
| B-COV-02 | API : `cv` (2 038 statements non couverts), puis `mail` (989), `photos` (600), `notes` (398), `admin` (343) | — | non calibrée |
| B-COV-03 | API : modules à 0 % (`contacts`, `calendar`, `settings`, `welcome`, `weather`) | — | non calibrée |
| B-COV-04 | GG-AI : premiers tests et job CI | — | non calibrée |
| B-COV-05 | Introduire des seuils globaux par palier, seulement une fois la couverture atteinte | B-COV-01 à B-COV-03 | non calibrée |
| B-COV-06 | Étendre le test de pile : rafraîchissement de session, déconnexion, approbation par l'API d'administration, envoi de fichier | — | 1 à 2 h |

## P3 : fonctionnel (après mise en ligne)

Reprendre `TODO_SPEC_DEV.md` (v0.1 à v1.0) et `TODO_GG_PROJECT_SETTINGS_SHARES_NOTES.md` dans cet ordre, en commençant par leurs P0 respectifs. Les fonctions **BLOCKED** de la matrice (Google, LinkedIn, météo) dépendent de B-OWN-01 et des clés des fournisseurs. Les fonctions **NOT RUN** (calendrier, contacts, CV, accueil, médias, aide, PWA, Android, Mailu, GG-AI) demandent d'abord un test avant toute évolution. Estimations non calibrées.
