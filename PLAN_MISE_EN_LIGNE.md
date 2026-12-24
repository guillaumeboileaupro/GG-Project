# Plan de finalisation de la mise en ligne de GG-Project

## Charge et périmètre immédiat - 24 décembre 2026

Estimation de **2 à 3 h de travail actif** pour terminer la mise en ligne de l'application personnelle sur la cible déjà convenue, sous réserve d'accès et de prérequis disponibles. Le propriétaire retient les cinq dépôts publics comme vitrine technique : aucun objectif d'installation grand public ni de nouvelle fonctionnalité. Les contrôles de confidentialité, de droits et de sécurité ne sont pas déclarés terminés par ce choix.

- Vérifier la configuration et la cible d'hébergement, le candidat existant et ses CI.
- Effectuer la qualification isolée puis préparer le démarrage, les vérifications de fonctionnement et le retour arrière.
- Actualiser les preuves de livraison et les liens du portfolio sans divulguer d'informations privées.

Les deux CI du candidat `39efdea6717bc216dcc8abd4a3f659c751a42a7b` ont réussi : [Monorepo](https://github.com/guillaumeboileaupro/GG-Project/actions/runs/51553688089) et [CV Agent API](https://github.com/guillaumeboileaupro/GG-Project/actions/runs/51553688141).

Aucune exposition réseau, suppression de données ou réécriture d'historique n'est autorisée par cette mise à jour documentaire. Le développement futur et les attentes liées aux validations ou à l'hébergement ne sont pas comptabilisés.

Date de référence : 24 décembre 2026. Priorité P0.

## Objectif et périmètre

Finaliser rapidement une publication GitHub qualifiée du code déjà existant, sans ajouter de fonctionnalités. Les cinq dépôts sont actuellement publics : GG-Project, GG-Shared, GG-API, GG-Front et GG-Infra. GG-Project référence quatre sous-modules ; GG-AI est intégré au dépôt racine. Une URL publique ne suffit pas à démontrer que la distribution est sûre, autorisée et reproductible.

La publication du code ne vaut pas autorisation d'exposer le service personnel, son NAS ou ses données sur Internet. Le développement futur est conservé dans [TODO_SPEC_DEV.md](TODO_SPEC_DEV.md). Le suivi opérationnel P0 est dans [TODO.md](TODO.md).

## Candidat de départ

| Élément | Preuve / état |
| --- | --- |
| GG-Project main | `9dcb5756e19b6016324e72ee9ed46c74ec5afa4a` ; PR #22 fusionnée |
| CI monorepo | [Succès](https://github.com/guillaumeboileaupro/GG-Project/actions/runs/51474772748) |
| CI CV Agent API | [Succès](https://github.com/guillaumeboileaupro/GG-Project/actions/runs/51474772824) |
| Tests | API : 506 réussis (55 suites) ; Front : 504 réussis |
| CI / couverture | Seuil ciblé CV Agent vérifié ; couverture API globale en lignes 44,62 % ; couverture Front globale non revalidée |
| Documentation de publication | PR #21 fusionnée dans `main` (`e7e9e737a6fe76883dd626e890728140f0c47d2a`) |
| Licence du code propre | Apache-2.0 choisie par le propriétaire ; LICENSE et NOTICE sur les branches par défaut des cinq dépôts ; vérification des droits tiers restante |
| Sous-modules | Les quatre SHA épinglés sont accessibles via le connecteur authentifié ; clone anonyme non validé, pointeurs inchangés |
| Qualification de publication | Non terminée : contrôles PUB-02 à PUB-08 ouverts |

Les résultats CI ne prouvent pas à eux seuls la sécurité, l'absence de données personnelles, les droits de diffusion ou le démarrage depuis un clone anonyme. Refaire les vérifications sur tout nouveau candidat retenu.

## Chemin critique

```mermaid
flowchart TD
    A["PUB-01 : Périmètre et candidat"] --> B["PUB-02 : Confidentialité et identifiants"]
    B --> C["PUB-03 : Audit et traitement"]
    A --> D["PUB-04 : Droits de diffusion"]
    C --> E["PUB-05 : Configuration publique"]
    D --> E
    E --> F["PUB-06 : Clone propre et qualification"]
    F --> G{"PUB-07 : GO du propriétaire ?"}
    G -->|Non| H["Traiter uniquement les blocages"]
    H --> F
    G -->|Oui| I["PUB-08 : Version et vérification publique"]
    I --> J["Reprise du développement sur accord"]
```

## Étapes et critères d'arrêt

| ID | Travail | Critère de validation | État |
| --- | --- | --- | --- |
| PUB-01 | Fixer périmètre, dépôt racine, sous-modules et candidat | Révisions et visibilité inventoriées, candidat initial identifié | Fait |
| PUB-02 | Contrôler les identifiants et les données personnelles | Révocations/rotations confirmées auprès des fournisseurs si nécessaires ; données et exports autorisés ou traités ; preuves conservées en privé | À faire |
| PUB-03 | Auditer l'ensemble des surfaces de diffusion | Historiques, refs, LFS, versions, CI, journaux, artefacts, issues et PR examinés ; résultats traités et recontrôlés | À faire |
| PUB-04 | Vérifier les droits | Licence, provenance et droits de diffusion confirmés pour chaque dépôt et ses contenus ; exclusions nécessaires traitées | Partiel : Apache-2.0 retenue et ajoutée ; audit des droits restant |
| PUB-05 | Qualifier les exemples et la documentation | Configuration factice, quick start reproductible, modules optionnels explicités, permissions CI vérifiées, limites documentées | À faire |
| PUB-06 | Qualifier le candidat sur un clone propre | Clone récursif anonyme ; SHA accessibles ; dépendances installables ; build, tests et démarrage isolé réussis ; tests critiques de sécurité applicables validés | À faire |
| PUB-07 | Présenter le bilan final | Aucune alerte bloquante non traitée ; preuves et limites par dépôt ; décision explicite GO/NO-GO | À faire |
| PUB-08 | Distribuer la version retenue | Révision/tag approuvé, notes et liens publics vérifiés, clonage anonyme revalidé, portfolio mis à jour si approuvé | À faire |

### PUB-02 et PUB-03 - Priorité immédiate

- Inventorier sans divulgation les données, documents, captures, exports, sauvegardes, fichiers de configuration et identifiants susceptibles d'être sensibles.
- Reprendre le suivi interne de rotation et vérifier le résultat auprès des fournisseurs. Une valeur factice actuelle n'établit pas à elle seule une révocation.
- Depuis un poste de confiance et un espace temporaire privé, utiliser le script existant `bash scripts/security/check-publication-history.sh` avec Git et une version récente de Gitleaks. Codes de sortie : 0 sans signal, 1 alerte, 2 contrôle incomplet. Vérifier séparément les surfaces que les miroirs Git ne couvrent pas.
- Si une exposition est confirmée, traiter en priorité le confinement et la rotation ; soumettre toute modification de visibilité, suppression ou réécriture d'historique au propriétaire. Ne pas publier de détails sensibles ni de preuves brutes. Un scan sans signal n'est pas un GO à lui seul.

### PUB-04 à PUB-06 - Validation de distribution

Pour chacun des cinq dépôts, renseigner un relevé de contrôle : SHA, date, visibilité, licence et provenance, résultat confidentialité, accès anonyme, résultat des tests applicables, limites et décision.

Le clone de qualification doit être sans compte privilégié, sans dépendance au NAS personnel et sans accès à des données réelles. Résoudre les sous-modules sur leurs SHA exacts, vérifier installation de GG-Shared et dépendances de build, lancer les commandes documentées du candidat et tester les parcours essentiels avec des données synthétiques. Ne pas exposer un service non qualifié.

### PR ouvertes - décision de livraison

| PR | Traitement |
| --- | --- |
| GG-Project #21 | Documentation de publication fusionnée |
| GG-Project #23 | Intégration de restauration, reportée par défaut ; réévaluer les revues et la base avant toute reprise |
| GG-Project #24 | Ajustement CI, reporté si le candidat reste vert et reproductible |
| GG-Shared #1, GG-API #5, GG-Front #6, GG-Infra #5 | Travaux techniques reportés par défaut ; ne sélectionner que les éventuels correctifs indispensables à la qualification |
| GG-Project #19 et #20 | Documentation et sujets complémentaires, non bloquants par défaut |

Ne pas fusionner toutes les PR en chaîne. Si PUB-06 démontre qu'une correction est indispensable, isoler le minimum nécessaire, obtenir la validation et relancer tous les contrôles concernés. En cas de reprise de l'intégration, vérifier la base cible, les révisions effectivement fusionnées dans les sous-modules et les CI du nouveau candidat. Ne pas modifier les seuils de contrôle actifs pour obtenir artificiellement un résultat vert.

### PUB-07 et PUB-08 - GO/NO-GO

Le GO exige la clôture des contrôles critiques, un candidat identifié, des preuves expurgées et l'accord du propriétaire. Le NO-GO implique la conservation du dernier candidat vérifié et le traitement des seuls blocages. La documentation technique ultérieure et la couverture globale cible ne constituent pas des blocages en soi.

Après GO, décider de la version avec le propriétaire, préparer les notes de publication (périmètre, dépendances, limites), vérifier README, licences et liens, puis contrôler la distribution depuis une session anonyme. Ne créer aucun tag ni release sans accord. Conserver les preuves privées ; publier seulement un bilan non sensible.

## Déploiement d'un service en ligne - distinct de la publication GitHub

Si une mise en ligne opérationnelle est souhaitée, elle nécessite un GO séparé : cible d'hébergement validée, configuration de production, TLS, authentification, isolation réseau, sauvegarde et restauration testées, supervision minimale, préflight et procédure de retour à la version précédente. Tester d'abord dans un environnement isolé. Aucun port personnel ni NAS n'est exposé par ce plan. Les choix d'infrastructure sont à valider avec le propriétaire.

## Après publication

Réévaluer et ordonner le backlog existant avec le propriétaire : stabilisation fonctionnelle, Settings/Shares/Notes, modules optionnels, intégration des restaurations utiles, couverture globale et évolution des versions. Aucune de ces étapes de développement n'est lancée dans le cadre de ce plan.

