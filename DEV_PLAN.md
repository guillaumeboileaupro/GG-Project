# Plan de développement de GG-Project

Ce plan fixe l'ordre des travaux. Le suivi et les preuves sont dans `TODO.md` ; le détail des lots futurs dans `docs/DEVELOPMENT_BACKLOG.md`. Il complète `docs/DEVELOPMENT_EXECUTION_PLAN.md` (règles de méthode) et `TODO_SPEC_DEV.md` (roadmap fonctionnelle) sans les remplacer.

## Phase achevée : qualification après publication (T01 à T15)

Mission menée du 23 au 25 décembre 2026. Chaque tâche ne commence qu'une fois ses dépendances prouvées.

```mermaid
flowchart TD
  T01["T01 Audit Git et sauvegarde"] --> T02["T02 Resynchronisation"]
  T02 --> T03["T03 Audit de sécurité"]
  T02 --> T06["T06 Sous-modules et dépendances"]
  T03 --> T04["T04 Stockage des artefacts"]
  T03 --> T05["T05 CI pour dépôts publics"]
  T04 --> T05
  T05 --> T07["T07 Réconciliation des PR"]
  T06 --> T07
  T07 --> T08["T08 Clone public vierge"]
  T08 --> T09["T09 Compilation et tests"]
  T09 --> T10["T10 Docker et intégration"]
  T09 --> T11["T11 Couverture"]
  T10 --> T12["T12 Documentation et diagrammes"]
  T11 --> T12
  T10 --> T13["T13 Audit fonctionnel"]
  T11 --> T13
  T12 --> T14["T14 Règles agents et skills"]
  T13 --> T14
  T14 --> T15["T15 Rapport final et backlog"]
```

Dans les faits, T10 et T11 ont été menées en parallèle. T11 n'a fait que mesurer, sans modifier de code.

## Phases suivantes

L'ordre est imposé par les dépendances, pas par les estimations : celles-ci restent largement **non calibrées** (voir le backlog).

```mermaid
flowchart LR
  P0["P0 Propriétaire : rotations, secret scanning, purge, RGPD"] --> P1S["P1 Sécurité : rechiffrement, Angular 20+"]
  CI["B-CI-01 Mémoire du build API : fait, GG-Project#37"] --> P1I["P1 Infra : socket proxy, nginx 404, PWA, README GG-Infra"]
  P1I --> P2["P2 Couverture : mesure réelle du front, modules API, GG-AI"]
  P1S --> P3["P3 Fonctionnel : TODO_SPEC_DEV et Settings, Shares, Notes"]
  P2 --> P3
```

Règles de passage d'une phase à l'autre :

1. **P0.** Les fonctions BLOCKED de la matrice ne sont pas reprises avant la rotation de leurs identifiants.
2. **P1.** Toute modification d'infrastructure rejoue le test de pile (`scripts/testing/compose-smoke/run.sh`) avant fusion.
3. **P2.** Pas de seuil global sans mesure préalable de tous les fichiers. Un seuil ne baisse jamais.
4. **P3.** Une fonction NOT RUN reçoit un test avant toute évolution. Une PR par lot. Aucune fusion sans accord explicite du propriétaire.
