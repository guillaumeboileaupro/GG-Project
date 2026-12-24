# TODO_SPEC_DEV.md

## Objectif

Ce document fixe la feuille de route technique de `GG-Project` hors logique commerciale.
Il sert de base de travail pour le développement, les revues de code et les interventions d'agents.

Le but n'est pas d'ajouter des fonctionnalités en vrac, mais de stabiliser un socle clair, modulaire, vérifiable et sécurisé.

## Priorité et ordre d'exécution - 24 décembre 2026

**Développement reporté jusqu'à la finalisation de la mise en ligne.** Les travaux de publication sont pilotés exclusivement par le [plan de mise en ligne](PLAN_MISE_EN_LIGNE.md) et le [TODO principal](TODO.md). Ce document reste le backlog technique ; ses versions v0.1 à v1.0, tâches et critères sont des objectifs à réévaluer, pas des versions déclarées prêtes.

- Phase immédiate : qualification du socle existant (confidentialité, sécurité, licences, reproductibilité, CI, documentation de distribution).
- Phase ultérieure : reprise des PR techniques, correctifs fonctionnels, nouvelles fonctionnalités, modularisation, dette et couverture globale.
- Ne pas engager d'implémentation avant la décision de reprise du propriétaire. Une correction réellement bloquante pour la mise en ligne doit être justifiée par une preuve et validée séparément.
- Ne pas imposer la fusion systématique des PR ouvertes ni l'atteinte de la couverture globale de 95 % comme condition de publication ; conserver les garde-fous CI actifs.

## Vision technique

`GG-Project` doit devenir une plateforme personnelle auto-hébergée permettant de centraliser des services privés dans une interface unique.

La direction technique retenue est:

```text
GG-Project = cloud personnel modulaire auto-hébergé
```

Le projet doit privilégier:

1. un démarrage local fiable;
2. une séparation stricte entre coeur et modules optionnels;
3. une sécurité forte des secrets, des fichiers et des accès;
4. une exploitation simple par Makefile et Docker;
5. une documentation utile, courte et maintenue.

## Périmètre coeur

Le coeur du projet doit rester limité aux éléments indispensables.

### Core obligatoire

- Authentification.
- Gestion utilisateur minimale.
- Dashboard principal.
- Stockage fichiers.
- Upload et download.
- Navigation dans l'arborescence.
- Création, renommage, déplacement et suppression de fichiers/dossiers.
- Vérification des droits d'accès par utilisateur.
- Logs techniques utiles au diagnostic.
- Sauvegarde et restauration testable.
- Audit d'environnement et audit sécurité.

### Modules optionnels

Ces modules ne doivent pas bloquer le démarrage du coeur:

- Google APIs: Drive, Gmail, Calendar, Contacts.
- Vaultwarden.
- Mailu.
- Photo AI.
- Météo.
- CV / profil public.
- LinkedIn.
- Monitoring avancé.

Règle: un module optionnel doit être activable explicitement, documenté, et désactivable sans casser le coeur.

## Principes de développement

### Ne pas empiler sans stabiliser

Avant toute nouvelle fonctionnalité, vérifier que les chemins existants suivants restent fonctionnels:

```bash
make up
make doctor
make open-local-app
```

### Changements minimaux

Chaque changement doit répondre à un besoin précis.
Les refontes larges sont à éviter sauf si elles réduisent clairement la complexité ou corrigent une dette structurelle.

### Sécurité par défaut

Aucun secret réel ne doit être commité.
Aucun contournement de sécurité ne doit être introduit sans justification explicite.
Les comportements de production doivent rester plus stricts que les comportements locaux.

### Services optionnels isolés

Un usage local simple ne doit pas lancer inutilement des services lourds ou sensibles.
Les profils Docker et les cibles Make doivent rendre cette séparation explicite.

## Roadmap technique - après mise en ligne

## v0.1 - Socle local stable

Objectif: permettre à un développeur de lancer le projet localement sans comprendre toute l'infra.

### Tâches

- [ ] Ajouter ou vérifier une cible `make init`.
- [ ] Vérifier l'initialisation des submodules.
- [ ] Vérifier la présence des fichiers `.env` requis.
- [ ] Fournir un message clair si `.env` manque.
- [ ] Créer automatiquement les volumes Docker externes nécessaires ou afficher une commande de correction.
- [ ] Vérifier que `make up` lance uniquement le coeur nécessaire.
- [ ] Vérifier que `make up-front` ne lance pas de services inutiles.
- [ ] Vérifier que `make doctor` détecte:
  - Docker absent;
  - mauvais daemon Docker;
  - Docker Snap;
  - ports occupés;
  - volumes manquants;
  - submodules non initialisés;
  - API indisponible;
  - front indisponible.
- [ ] Documenter les URL locales finales.

### Critères de validation

- [ ] `make init` est exécutable plusieurs fois sans casser l'état local.
- [ ] `make up` démarre le coeur sur une machine propre correctement préparée.
- [ ] `make doctor` produit un diagnostic lisible.
- [ ] `make down` arrête proprement les services.

## v0.2 - Cloud personnel core

Objectif: rendre le coeur utilisable au quotidien.

### Tâches

- [ ] Stabiliser login / logout / refresh token.
- [ ] Vérifier les rôles et droits utilisateur.
- [ ] Stabiliser le dashboard principal.
- [ ] Stabiliser l'upload de fichiers.
- [ ] Stabiliser le download de fichiers.
- [ ] Stabiliser la navigation NAS.
- [ ] Stabiliser création, renommage, déplacement et suppression.
- [ ] Empêcher les accès hors racine de stockage.
- [ ] Empêcher le path traversal.
- [ ] Vérifier l'isolation des fichiers par utilisateur.
- [ ] Ajouter des tests de non-régression sur les opérations fichiers.
- [ ] Ajouter une sauvegarde manuelle documentée.
- [ ] Ajouter un test de restauration documenté.

### Critères de validation

- [ ] Un utilisateur peut déposer, lister, télécharger, déplacer, renommer et supprimer ses fichiers.
- [ ] Un utilisateur ne peut pas accéder aux fichiers d'un autre utilisateur.
- [ ] Les chemins absolus et les `../` sont rejetés.
- [ ] Une sauvegarde peut être créée.
- [ ] Une restauration peut être testée sans détruire les données existantes.

## v0.3 - Sécurité et exposition contrôlée

Objectif: préparer une exposition web maîtrisée, sans supposer que le projet est déjà prêt pour une production publique large.

### Tâches

- [ ] Vérifier que les secrets critiques sont obligatoires et forts en production.
- [ ] Vérifier `FORCE_HTTPS=true` en production.
- [ ] Vérifier les headers de sécurité.
- [ ] Vérifier la configuration CORS stricte.
- [ ] Vérifier les limites de débit.
- [ ] Vérifier les limites d'upload.
- [ ] Vérifier les types MIME autorisés si la restriction est activée.
- [ ] Vérifier que Swagger n'est pas exposé en production par défaut.
- [ ] Vérifier la politique de cookies et CSRF.
- [ ] Scanner les secrets dans le dépôt.
- [ ] Scanner les dépendances vulnérables.
- [ ] Documenter une checklist `preflight-prod`.
- [ ] Ajouter ou stabiliser une cible `make preflight-prod`.

### Critères de validation

- [ ] `make security-audit` signale les risques bloquants.
- [ ] `make env-audit` distingue clairement local, prod et optionnel.
- [ ] Aucun secret réel n'est présent dans le dépôt.
- [ ] Une configuration prod faible échoue explicitement.

## v0.4 - Modularisation

Objectif: rendre les modules optionnels activables sans complexifier le coeur.

### Tâches

- [ ] Définir les profils Docker officiels:
  - `core`;
  - `dev`;
  - `prod`;
  - `vault`;
  - `mail`;
  - `google`;
  - `photo-ai`;
  - `monitoring`.
- [ ] Vérifier que Vaultwarden peut être lancé et arrêté séparément.
- [ ] Vérifier que Mailu reste strictement optionnel.
- [ ] Vérifier que Google APIs restent optionnelles.
- [ ] Vérifier que Photo AI ne bloque jamais le coeur.
- [ ] Documenter les variables d'environnement par module.
- [ ] Ajouter une page de documentation par module si nécessaire.

### Critères de validation

- [ ] Le coeur démarre sans Google, Vaultwarden, Mailu ni Photo AI.
- [ ] Chaque module optionnel a une commande d'activation claire.
- [ ] La désactivation d'un module ne casse pas l'application principale.

## v1.0 - Plateforme maintenable

Objectif: atteindre une base propre, documentée et maintenable.

### Tâches

- [ ] Finaliser la documentation développeur.
- [ ] Finaliser la documentation d'exploitation locale.
- [ ] Finaliser la documentation d'exploitation serveur.
- [ ] Ajouter une matrice des commandes Make.
- [ ] Ajouter une matrice des variables d'environnement.
- [ ] Ajouter une procédure de backup / restore complète.
- [ ] Ajouter des tests e2e sur les parcours critiques.
- [ ] Stabiliser la CI si elle existe ou créer une CI minimale.
- [ ] Ajouter une politique de versionnement.
- [ ] Ajouter un changelog.

### Critères de validation

- [ ] Un nouveau développeur peut comprendre le projet depuis le README et `TODO_SPEC_DEV.md`.
- [ ] Les commandes principales sont documentées et testées.
- [ ] Les modules optionnels sont identifiés clairement.
- [ ] Les risques connus sont documentés.

## Backlog technique détaillé - reporté

## Infra / Docker

- [ ] Vérifier la création des réseaux externes.
- [ ] Vérifier la création des volumes externes.
- [ ] Supprimer toute dépendance inutile au socket Docker brut.
- [ ] Garder `docker-socket-proxy` en lecture limitée.
- [ ] Vérifier les healthchecks utiles.
- [ ] Éviter les builds lourds pour un simple démarrage front.
- [ ] Clarifier les profils Compose.
- [ ] Documenter local vs prod.

## API

- [ ] Vérifier la robustesse JWT / refresh token.
- [ ] Vérifier expiration et rotation des tokens.
- [ ] Vérifier les guards NestJS.
- [ ] Vérifier les DTOs et validations d'entrée.
- [ ] Vérifier les erreurs HTTP propres.
- [ ] Ajouter des tests sur fichiers et permissions.
- [ ] Ajouter des tests sur Google OAuth si maintenu dans le core technique.
- [ ] Vérifier les limites de body et upload.

## Frontend

- [ ] Vérifier le parcours login.
- [ ] Vérifier le dashboard.
- [ ] Vérifier l'explorateur fichiers.
- [ ] Vérifier les messages d'erreur utilisateur.
- [ ] Vérifier responsive minimal.
- [ ] Vérifier les tests Angular existants.
- [ ] Ajouter des tests e2e sur le parcours fichier.
- [ ] Éviter les dépendances directes à des modules optionnels.

## Shared

- [ ] Stabiliser les DTOs réellement partagés.
- [ ] Supprimer ou isoler les types inutilisés.
- [ ] Vérifier la compatibilité API/front.
- [ ] Garder le package léger.
- [ ] Documenter les exports publics.

## Sécurité

- [ ] Faire un scan secrets.
- [ ] Faire un audit des variables sensibles.
- [ ] Vérifier CORS.
- [ ] Vérifier CSRF.
- [ ] Vérifier rate-limit.
- [ ] Vérifier path traversal.
- [ ] Vérifier upload dangereux.
- [ ] Vérifier droits admin.
- [ ] Vérifier exposition Traefik.
- [ ] Vérifier dashboard Traefik non public sans protection.
- [ ] Vérifier logs sans secrets.

## Backup / Restore

- [ ] Documenter ce qui est sauvegardé.
- [ ] Documenter ce qui n'est pas sauvegardé.
- [ ] Tester sauvegarde Mongo.
- [ ] Tester sauvegarde fichiers.
- [ ] Tester sauvegarde Vaultwarden si module activé.
- [ ] Tester restauration dans un volume séparé.
- [ ] Interdire toute restauration destructive sans confirmation explicite.

## Documentation

- [ ] Nettoyer le README racine.
- [ ] Séparer README utilisateur, README dev et README infra si nécessaire.
- [ ] Ajouter une section `Quick start`.
- [ ] Ajouter une section `Troubleshooting`.
- [ ] Ajouter une section `Architecture`.
- [ ] Ajouter une section `Security model`.
- [ ] Ajouter une section `Modules optionnels`.
- [ ] Ajouter une section `Backup / Restore`.

## Commandes Make à viser

Ces commandes doivent devenir les points d'entrée stables du projet:

```bash
make help
make init
make up
make up-front
make down
make doctor
make env-audit
make security-audit
make preflight-prod
make backup-create
make backup-restore-test
make git-status
make git-sync
```

## Règles pour agents de code

Avant de modifier:

Vérifier que la reprise du développement a été autorisée, ou que la correction strictement bloquante a reçu une validation spécifique.

1. Lire `AGENT.md`.
2. Lire ce fichier.
3. Identifier le sous-repo concerné.
4. Vérifier si le changement touche le coeur ou un module optionnel.
5. Proposer le plus petit changement utile.

Après modification:

1. Résumer les fichiers modifiés.
2. Indiquer les validations faites.
3. Indiquer les validations non faites.
4. Indiquer les risques restants.
5. Ne pas masquer les hypothèses.

## Ordre de priorité recommandé après publication

1. Stabiliser `make init` / `make up` / `make doctor`.
2. Stabiliser les submodules.
3. Stabiliser le coeur fichiers/NAS.
4. Ajouter les tests de sécurité fichiers.
5. Stabiliser backup / restore.
6. Séparer clairement les modules optionnels.
7. Nettoyer la documentation.
8. Préparer `preflight-prod`.

## Définition de terminé

Une tâche de ce document est considérée terminée seulement si:

- le comportement attendu est décrit;
- le changement est minimal;
- les tests ou vérifications pertinents ont été lancés;
- les limites sont documentées;
- les modules optionnels ne sont pas rendus obligatoires;
- aucun secret n'est exposé;
- le compte rendu indique clairement ce qui reste à vérifier.
