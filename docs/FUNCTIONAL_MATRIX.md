# Matrice fonctionnelle de GG-Project

Audit du 2026-12-25 sur `main` (GG-Project 971881d ; GG-API 1ce3aa3, GG-Front 552bc45, GG-Infra fc45269). Aucune fonctionnalité n'a été développée pendant cet audit.

## Statuts

| Statut | Signification |
| --- | --- |
| **PASS** | Exercé de bout en bout sur la pile réelle par le test de pile Compose (CI). |
| **PARTIAL** | Implémenté côté front et API, routes concordantes ; tests automatisés sur au moins un côté, mais pas d'exécution de bout en bout, ou seulement d'une partie du parcours. |
| **NOT RUN** | Implémenté, mais sans test automatisé d'un côté comme de l'autre et jamais exécuté pendant la qualification. |
| **BLOCKED** | Dépend d'un service ou d'un identifiant externe indisponible pendant la qualification. |
| **NOT IMPLEMENTED** | Aucun code correspondant. |
| **FAIL** | Défaut constaté et non corrigé. |

Sources : test de pile Compose (26 contrôles, GG-Project#33), suites unitaires rejouées sur un clone neuf (API 513 tests, front 504 tests), couverture mesurée en T11, configuration Compose résolue. La couverture front ne porte que sur les fichiers chargés par les specs : un module sans spec n'est pas mesuré.

Concordance front/API : les 181 chemins de `GG-Front/src/app/core/api/endpoints.ts` correspondent tous à une route déclarée par GG-API (contrôle statique des chemins, sans les méthodes HTTP). Aucun écran n'appelle de point d'accès inexistant.

## Matrice

| Fonction | Front (route ; specs) | API (module ; specs ; couverture) | Dépendance externe | Statut | Justification |
| --- | --- | --- | --- | --- | --- |
| Inscription, connexion, session, `/auth/me` | `/register`, `/login` ; 5 specs | `auth` ; 7 specs ; 99 % | — | **PASS** | Test de pile : compte en attente, refus avant approbation, doublon refusé, connexion, jeton, profil, mauvais jeton, mauvais mot de passe. |
| Politique d'origine, CSRF, en-têtes de sécurité, redirection HTTPS | — | `common` ; 13 specs ; 82 % | — | **PASS** | Test de pile : origine étrangère 403, HSTS, nosniff, CSP, 301 vers HTTPS. |
| Santé et persistance | — | `health` | — | **PASS** | Test de pile : `/health` 200 ; connexion et compte conservés après redémarrage de l'API puis de la pile. |
| Front servi (coquille Angular, repli SPA) | toutes routes | — | — | **PASS** | Test de pile : `/` et `/login` 200 avec `<app-root>`. |
| Rafraîchissement de session, déconnexion | `core/auth/auth.interceptor` ; spec | `auth` ; rotation et réutilisation testées | — | **PARTIAL** | Tests unitaires ; non exercé par le test de pile. |
| Approbation des comptes par un administrateur | `/admin/users` ; specs admin partielles | `admin` ; 4 specs ; 51 % | — | **PARTIAL** | Tests unitaires ; le test de pile simule l'activation en base. |
| MFA administrateur | — | `auth` ; tests MFA | — | **PARTIAL** | Tests unitaires ; aucun parcours réel avec code TOTP. |
| Mot de passe oublié et réinitialisation | `/forgot-password`, `/reset-password` ; specs | `auth` ; 99 % | SMTP | **PARTIAL** | Tests unitaires ; l'envoi du courriel exige un serveur SMTP non configuré. |
| Connexion Google (OAuth) | `/auth/google/callback` | `mail` (auth/google) ; 11 % | Google OAuth | **BLOCKED** | Secret client exposé à faire tourner par le propriétaire (TODO.md, PUB-02). |
| Drive (dossiers, fichiers, volumes, corbeille) | `/drive` ; 6 specs ; 98 % | `drive` ; 1 spec ; 39 % | — | **PARTIAL** | Bonne couverture front, faible côté API ; aucun envoi réel de fichier. |
| Fichiers (envoi, liste, téléchargement, ZIP) | `/files` ; 0 spec | `files` ; 3 specs ; 99 % | — | **PARTIAL** | API couverte, écran sans test. |
| Stockage et volumes | `/storage/:type` ; 0 spec | `storage` ; 2 specs ; 99 % | — | **PARTIAL** | API couverte, écran sans test. |
| Photos (chronologie, envoi, analyse locale) | `/photos` ; 4 specs ; 98 % | `photos` ; 1 spec ; 25 % | — | **PARTIAL** | API peu couverte. |
| Analyse IA des photos (GG-AI) | `/photos` | `photos` (appel HTTP vers GG-AI) | service GG-AI | **NOT RUN** | GG-AI n'a ni test ni CI et n'est pas dans la pile de production ; le repli local n'a pas été exécuté. |
| Albums et tri d'images | `/albums` ; 1 spec ; `image-triage` 0 spec | `albums` ; 0 spec ; 7 % | — | **PARTIAL** | Seul le composant albums est testé. |
| Médias | `/media` ; 0 spec | via photos et fichiers | — | **NOT RUN** | Aucun test de l'écran. |
| Partages (création, lien public `/s/:token`) | `/shares`, `/s/:token` ; 1 spec (panneau) | `shares` ; 2 specs ; 38 % | — | **PARTIAL** | Visionneuse publique sans test. |
| Notes (pages, dossiers, révisions) | `/notes` ; 3 specs ; 99 % | `notes` ; 1 spec ; 26 % | — | **PARTIAL** | API peu couverte. |
| Calendrier (événements, anniversaires) | `/calendar` ; 0 spec | `calendar` ; 0 spec ; 0 % | — | **NOT RUN** | Aucun test. |
| Synchronisation Google Agenda | `/calendar` | `mail` (google/calendar) | Google OAuth | **BLOCKED** | Dépend du secret Google. |
| Contacts | `/contacts` ; 0 spec | `contacts` ; 0 spec ; 0 % | — | **NOT RUN** | Aucun test. |
| Import Google Contacts | `/contacts` | `contacts/google` | Google OAuth | **BLOCKED** | Dépend du secret Google. |
| Messagerie (Gmail) | `/mail` ; 0 spec | `mail` ; 1 spec ; 11 % | Google OAuth | **BLOCKED** | Dépend du secret Google. |
| Météo | `/weather` ; 0 spec | `weather` ; 0 spec ; 0 % | clé de fournisseur météo | **BLOCKED** | Aucune clé `WEATHER_API_KEY` / `METEOFRANCE_API_KEY` disponible ; aucun test. |
| Gestionnaire de mots de passe | `/password-manager`, `/password-vault` ; 0 spec | `vault` ; 2 specs ; 92 % | Vaultwarden (profil `vault`) | **PARTIAL** | API testée ; écrans sans test ; Vaultwarden absent de la pile testée. |
| Mes CV (liste, édition) | `/cv`, `/cv/edit/:id` ; 0 spec | `cv` ; 0 spec ; 1 % | — | **NOT RUN** | Aucun test. |
| CV publics (`/u/:username`, `/cv/:username`) | composants publics ; 0 spec | `cv` | — | **NOT RUN** | Aucun test. |
| Import LinkedIn | — | `cv/linkedin` | LinkedIn OAuth | **BLOCKED** | Aucun identifiant LinkedIn. |
| Agent CV (génération, mémoire, import) | `/admin/cv-agent…` ; specs ; 99,6 % | `cv-agent` ; 15 specs ; seuil 95 % sur 6 fichiers | — | **PARTIAL** | Garde de couverture ciblée en CI ; pas de génération réelle de bout en bout. |
| Site public et formulaire de contact | `/cv`, `/contact`, `/about` ; 0 spec | `public-contact` ; 1 spec ; 77 % | — | **PARTIAL** | API testée, pages sans test. |
| Accueil et tableau de bord | `/accueil` ; 0 spec | `welcome` ; 0 spec ; 0 % | — | **NOT RUN** | Aucun test. |
| Paramètres et sécurité du compte | `/settings` ; 11 specs ; 99 % | `settings` ; 0 spec ; 0 % | — | **PARTIAL** | Écran testé, API sans test. |
| Compte utilisateur | `/user` ; 0 spec | `users` ; 2 specs ; 77 % | — | **PARTIAL** | API testée, écran sans test. |
| Administration (groupes, ACL, journaux, redondance du stockage) | `/admin/*` ; 6 specs pour 16 fichiers | `admin` 51 % ; `groups`, `memberships` 0 spec | — | **PARTIAL** | Couverture inégale ; groupes et adhésions sans test. |
| Supervision | `/monitoring` ; 0 spec | `monitoring` ; 1 spec ; 95 % | — | **PARTIAL** | API testée, écran sans test. |
| Aide | `/help` ; 0 spec | — | — | **NOT RUN** | Page statique sans test. |
| Lanceur local de bureau | — | — | — | **PARTIAL** | 18 tests et seuil de 95 % en CI ; non lancé sur un bureau. |
| Démonstrateur (démarrage, réinitialisation) | — | — | domaine public, ACME | **PARTIAL** | Pile et ressources externes vérifiées par le test de pile ; `demo-up.sh` avec ACME et `demo-reset.sh` non exécutés. |
| Variante PWA et application Android (Capacitor) | — | — | — | **NOT RUN** | Image PWA non construite ; APK non construit. |
| Serveur de courriel Mailu | — | — | profil `mail`, DNS | **NOT RUN** | Hors pile testée. |

Aucune ligne **FAIL** : les six défauts d'infrastructure constatés pendant la qualification (GG-Infra#7 à #12) sont corrigés et vérifiés par le test de pile. Aucune ligne **NOT IMPLEMENTED** : chaque écran routé dispose de son API.

## Synthèse

| Statut | Nombre |
| --- | --- |
| PASS | 4 |
| PARTIAL | 20 |
| NOT RUN | 10 |
| BLOCKED | 6 |
| NOT IMPLEMENTED | 0 |
| FAIL | 0 |
| **Total** | **40** |

## Constats

- Seuls l'authentification, les protections transverses et le service du front sont prouvés de bout en bout. Les fonctions métier (drive, photos, notes, partages) reposent sur des tests unitaires d'un seul côté.
- Modules API sans aucun test : `calendar`, `contacts`, `cv`, `settings`, `welcome`, `weather`, `albums`, `groups`, `memberships`. Écrans sans test, notamment : calendrier, contacts, CV, mail, médias, tableau de bord, partages, pages publiques, fichiers, stockage, météo, mots de passe, compte, supervision.
- Six fonctions dépendent d'identifiants externes ; quatre d'entre elles attendent la rotation du secret Google par le propriétaire.
- L'ancien module `GG-API/src/acl/` (route `/acl`), inutilisé, a été supprimé le 2026-12-26 à la demande du propriétaire ; le système d'ACL en service reste `AclRulesService` (`/admin/acl`).
- Piste pour relever les statuts sans développer de fonctionnalité : étendre le test de pile aux parcours drive, notes et partages avec des données synthétiques.
