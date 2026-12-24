# GG-Project - Settings, Shares et Notes

> Développement reporté. La priorité actuelle est le [passage en public](TODO.md). Après publication, revérifier ces écarts sur les sous-modules retenus avant de choisir les travaux. Les niveaux P0 à P2 indiquent les anciennes priorités fonctionnelles. Signaler dès maintenant dans le bilan de publication tout risque de divulgation identifié.

État historique vérifié sur `GG-Project/main` et sur les révisions de sous-modules actuellement référencées :

- `GG-API` : `a3cf84e70c1df5afaa249c9071443abb9b195860`
- `GG-Front` : `4e27dffed2e8ff49a46a74078de1baead3510c6c`
- `GG-Infra` : `3e6701dc644c28fce690f2149eeef8f029146067`

Le document d'origine n'est plus un plan d'implémentation à exécuter intégralement : les trois modules existent déjà. Ce TODO ne conserve que les écarts encore observés.

## P0 — Corriger les partages cassés ou incohérents

- [ ] Aligner le contrat de `GET /shares` entre le backend et le frontend.
  - Le frontend attend `ShareListResponseDto` avec `items`, pagination et filtres.
  - Le backend retourne actuellement directement un tableau.
  - Ajouter au contrôleur les query params `state`, `targetType`, `q`, `page`, `pageSize`.
  - Implémenter filtrage et pagination côté MongoDB, puis retourner `{ items, page, pageSize, total }`.

- [ ] Ajouter `ownerUserId` au schéma `Share` et à tous les accès MongoDB.
  - Index attendu : `{ ownerUserId: 1, createdAt: -1 }`.
  - Éviter de charger tous les partages avant de vérifier indirectement la propriété des cibles.
  - Filtrer directement les lectures, modifications, révocations et réactivations par propriétaire.

- [ ] Revoir l'unicité `{ targetType, targetId }`.
  - Cet index impose un seul lien par cible pour tous les utilisateurs.
  - Choisir explicitement entre un lien actif par cible et plusieurs liens par cible.
  - Si plusieurs liens sont autorisés, supprimer cet index unique.
  - Si un seul lien est voulu, inclure au minimum `ownerUserId` dans l'index.

- [ ] Implémenter réellement `visibility`, `allowDownload` et `allowPreview`.
  - Ajouter les champs au schéma et aux DTO.
  - Les prendre en compte dans `updateShare()` et dans le payload public.
  - Interdire les routes de téléchargement lorsque `allowDownload === false`.

- [ ] Unifier les routes publiques de partage.
  - Le backend expose actuellement `/s/:token`.
  - le service Angular attend `/public/shares/:token`.
  - Choisir un contrat API canonique et mettre à jour backend, frontend, proxy et tests.
  - Conserver `/s/:token` pour la route Angular publique si souhaité, sans la confondre avec la route API.

- [ ] Connecter les partages aux nouvelles pages Notes.
  - Les pages modernes utilisent `note_pages` et `note_blocks`.
  - `SharesService` résout actuellement le modèle historique `Note`.
  - Ajouter un type canonique `note_page` ou migrer proprement le type `note`.
  - Vérifier le propriétaire dans `NotePage`.
  - Retourner la page et ses blocs dans le payload public minimal.

- [ ] Implémenter les endpoints Notes annoncés par le frontend :
  - `POST /notes/pages/:id/share` ;
  - `GET /notes/pages/:id/shares`.
  - Ou supprimer ces endpoints du client et faire passer explicitement le partage par `/shares`.

- [ ] Corriger le viewer public Notes.
  - Le client appelle actuellement `/public/notes/:token`, tandis que le système de partage principal utilise une autre route.
  - Afficher des états distincts pour lien introuvable, expiré et révoqué.
  - Rendre les blocs `note_blocks` en lecture seule, sans contrôles privés.
  - N'afficher l'export Markdown que si le partage autorise le téléchargement.

## P1 — Fiabiliser Settings et la gestion du compte

- [ ] Compléter la suppression de compte.
  - La suppression actuelle efface surtout `UserSettings`, sessions, refresh tokens, anciennes notes et événements calendrier.
  - Ajouter les nouvelles collections Notes : pages, blocs, liens, templates et révisions.
  - Traiter également partages, fichiers/métadonnées Drive, photos, albums et données des autres modules appartenant à l'utilisateur.
  - Définir une stratégie explicite pour les fichiers physiques : suppression, quarantaine ou conservation réglementaire.
  - Utiliser une transaction MongoDB lorsque disponible, ou un job idempotent et reprenable.

- [ ] Compléter l'export de compte.
  - L'export utilise encore le modèle historique `Note`.
  - Ajouter `note_pages`, `note_blocks`, liens, templates et révisions.
  - Inclure clairement les partages et les paramètres utilisateur.
  - Pour les exports volumineux, créer un job asynchrone avec statut et téléchargement temporaire.

- [ ] Fiabiliser l'identification de la session courante.
  - Le rapprochement actuel repose sur `userAgent + IP`, qui n'identifie pas une session de manière fiable.
  - Porter un identifiant de session dans le JWT/access token et l'utiliser pour `isCurrent` et `keepCurrent`.

- [ ] Vérifier la révocation complète après changement de mot de passe.
  - Tester que tous les refresh tokens deviennent inutilisables immédiatement.
  - Tester la réutilisation d'un ancien refresh token après révocation.

- [ ] Décider si la suppression de compte doit rester immédiate.
  - Le code effectue actuellement un hard delete.
  - Pour un environnement réel, envisager une demande confirmée, un délai de grâce et une suppression asynchrone auditée.

- [ ] Créer ou mettre à jour `docs/SETTINGS_API.md`.
  - Documenter `/me`, `/settings`, `/security/*`, `/account/export` et `DELETE /account`.
  - Ajouter les exemples de requêtes/réponses et les effets de révocation.

## P1 — Terminer l'expérience Notes

- [ ] Ajouter le panneau Backlinks dans l'interface.
  - L'API existe mais aucun panneau Backlinks complet n'a été observé dans le composant principal.

- [ ] Ajouter l'interface Templates.
  - Les endpoints existent.
  - Ajouter « créer un modèle depuis la page » et « nouvelle page depuis un modèle ».

- [ ] Ajouter l'interface des révisions.
  - Les endpoints de création, liste et restauration existent.
  - Ajouter l'historique et une confirmation avant restauration.

- [ ] Ajouter les actions complètes du menu de page.
  - Renommer, dupliquer, déplacer, archiver, supprimer et restaurer.

- [ ] Vérifier les blocs imbriqués et les toggles.
  - Confirmer que `parentBlockId` est modifiable depuis l'UI.
  - Afficher correctement les enfants et leur indentation.

- [ ] Vérifier le flux image/fichier depuis Drive.
  - Le bloc doit référencer un asset possédé par l'utilisateur.
  - Ne pas accepter une URL ou un `assetId` non autorisé sans validation serveur.

- [ ] Améliorer la file d'autosave.
  - Fusionner les patches successifs du même bloc pour éviter les requêtes obsolètes.
  - Empêcher qu'un ancien patch rejoué écrase une modification plus récente.
  - Avertir avant fermeture/navigation lorsqu'une file est encore en erreur.
  - Ajouter des tests de panne réseau, retry et édition concurrente locale.

- [ ] Compléter le hard delete d'une page Notes.
  - Le service supprime pages, blocs, liens et révisions.
  - Ajouter la révocation/suppression des partages liés à la page.

## P2 — Tests et documentation des partages

- [ ] Ajouter des tests d'intégration du contrat `GET /shares`.
  - États actif, expiré, révoqué.
  - Recherche, type, pagination et isolation entre utilisateurs.

- [ ] Ajouter des tests d'autorisation multi-utilisateur.
  - Un utilisateur ne peut ni lire, modifier, révoquer ni réactiver le partage d'un autre.
  - Une cible supprimée ou transférée ne doit pas rester publiquement accessible.

- [ ] Ajouter des tests publics de partage.
  - `404` token inconnu.
  - `410` avec code `expired`.
  - `410` avec code `revoked`.
  - téléchargement refusé si `allowDownload=false`.
  - aucune fuite de `userId`, chemin de stockage ou métadonnée privée.

- [ ] Ajouter des tests E2E Angular.
  - Création et copie d'un lien depuis Drive/Photos/Notes.
  - Onglets Actifs/Expirés/Révoqués.
  - Modification de l'expiration.
  - Viewer public fonctionnel sans session.
  - Messages propres, sans erreur serveur brute.

- [ ] Documenter le contrat Shares.
  - Routes privées et publiques.
  - Structure exacte des DTO.
  - Politique d'expiration/révocation.
  - Types de cibles supportés.

## P2 — Infra et validation globale

- [ ] Ajouter ou vérifier un healthcheck MongoDB dans les variantes Compose réellement utilisées.
- [ ] Faire dépendre le healthcheck API de `/health` plutôt que d'une route métier protégée.
- [ ] Vérifier les mêmes variables d'environnement dans les Compose local, simple et production.
- [ ] Exécuter les validations sur les révisions réellement référencées par `GG-Project` :
  - `GG-API` : typecheck, tests et couverture ;
  - `GG-Front` : typecheck, tests et E2E ;
  - `GG-Shared` : build, tests et compatibilité des DTO ;
  - `GG-Infra` : `docker compose config` puis démarrage et healthchecks.

## Déjà réalisé — ne pas recréer

- [x] Schéma utilisateur avec profil, username unique sparse, avatar et date de dernière connexion.
- [x] Collection `user_settings` avec paramètres d'apparence, locale, notifications, confidentialité, sécurité et avancés.
- [x] Endpoints protégés `/me`, `/settings`, changement de mot de passe et gestion des sessions.
- [x] Export et suppression de compte de base, à compléter plutôt qu'à réécrire.
- [x] Schémas et CRUD principaux des pages et blocs Notes.
- [x] Recherche Notes sur pages et contenu aplati des blocs.
- [x] Backlinks, templates et révisions côté API.
- [x] Éditeur Angular en blocs avec slash menu, drag-and-drop et autosave avec retry.
- [x] CRUD de base des partages, expiration, révocation et résolution publique pour plusieurs types historiques.
- [x] MongoDB, Redis, API, frontend et health endpoint déjà présents dans l'infrastructure Docker.

## Ordre de livraison à réexaminer après publication

1. Corriger le contrat `GET /shares` et unifier les routes publiques.
2. Ajouter `ownerUserId` et revoir les index du modèle Share.
3. Connecter `note_pages`/`note_blocks` au partage public.
4. Compléter suppression et export de compte.
5. Terminer Backlinks/Templates/Révisions dans l'UI Notes.
6. Ajouter les tests multi-utilisateur et E2E.
7. Finaliser documentation et validation Docker.
