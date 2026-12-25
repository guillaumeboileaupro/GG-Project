# Audit de sécurité après publication

Audit du 24 décembre 2026, revérifié le 25 décembre 2026. Ceci est la version publique. Elle ne contient aucune valeur sensible, ni chemin d'archive, ni identifiant de commit concerné, ni comptage de données. Le détail est conservé hors dépôt par le propriétaire.

## Périmètre et méthode

- Périmètre : les cinq dépôts publics, examinés depuis des clones `--mirror` (branches, tags et `refs/pull/*`).
- Recherche de secrets : Gitleaks 8.30.1, binaire vérifié par somme de contrôle.
- Configuration : contrôles Git et API GitHub en lecture seule.
- Dépendances : `npm audit`.

## Constats et état

| Domaine | Constat | État au 25 décembre 2026 |
| --- | --- | --- |
| Fichiers suivis sur les branches par défaut | Des exports de données locales et de configuration avaient été versionnés | Retirés du suivi et ignorés (GG-Project#26, GG-Infra#6). **Ils subsistent dans l'historique** : décision du propriétaire, sans réécriture pour l'instant |
| Historiques de GG-API, GG-Front, GG-Infra | Fichiers d'environnement présents dans d'anciens commits | Historiques réécrits avant l'audit. D'anciennes références de PR, en lecture seule, conservent ces contenus : seul GitHub Support peut les purger (action du propriétaire) |
| GG-Shared | Aucun signalement | — |
| Jetons d'accès GitHub | Un jeton personnel servait à cloner les sous-modules | Jetons concernés révoqués (refus HTTP 401 vérifié). Secret Actions supprimé (0 secret restant). Sous-modules clonés anonymement en HTTPS |
| Secrets applicatifs | Certaines valeurs exposées dans l'historique étaient encore en service | Secrets locaux principaux tournés le 24 décembre 2026. Rotations restantes, dont le secret client Google OAuth : propriétaire (TODO.md, PUB-02). Aucune rotation n'est supposée faite sans preuve |
| Workflows | Permissions et épinglage | `contents: read`, actions épinglées par SHA, `persist-credentials: false`, artefacts uniquement en cas d'échec (3 jours). Approbation de PR par les workflows désactivée |
| Détection GitHub | Secret scanning et push protection | **Désactivés** sur les cinq dépôts : à activer par le propriétaire (gratuit pour un dépôt public) |
| Dépendances front | `npm audit` signale des vulnérabilités, directes sur Angular 19 (avis XSS) | Ouvert : migration vers Angular 20 ou plus, inscrite au backlog |
| Dépendances API | Résultats instables d'une exécution à l'autre (registre) | **NOT RUN** fiable |
| Données personnelles | Des données de tiers ont figuré dans l'historique | Évaluation RGPD : propriétaire |

## Infrastructure (constats de T10, non corrigés)

- Traefik monte directement le socket Docker alors qu'un `docker-socket-proxy` est prévu.
- Traefik signale que l'option `PreferServerCipherSuites` est sans effet.
- nginx sert `index.html` (statut 200) pour une ressource absente.

## Actions du propriétaire

1. Décider d'une éventuelle purge de l'historique de GG-Project, puis demander à GitHub Support de purger les caches et les anciennes références de PR.
2. Faire tourner le secret client Google OAuth et les autres identifiants encore en service, chez chaque fournisseur.
3. Planifier la rotation de `SESSION_SECRET` et de `GOOGLE_TOKEN_ENCRYPTION_SALT` avec une migration de rechiffrement.
4. Activer secret scanning et push protection sur les cinq dépôts.
5. Mener l'évaluation RGPD.
6. Séparer les secrets de production de ceux du poste local.
