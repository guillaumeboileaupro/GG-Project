# Plan d'exécution - sécurisation et méthode GG-Project

Date de cadrage : 2026-11-08. Statut : **PLANIFIÉ - aucune phase d'exécution autorisée par ce document**.

## 1. Objet et sources

Adapter la méthode de coordination de Control-TV à GG-Project sans déplacer les responsabilités de `GG-Front`, `GG-API`, `GG-Shared`, `GG-Infra` ni du service optionnel `GG-AI`.

Références :
- `AGENTS.md` : règles applicables aux agents ;
- `docs/GG_PROJECT_REALITY.md` : architecture et constats de la PR #19 ;
- `docs/ARTCRAFT_INTEGRATION.md` : cadrage ArtCraft, sans implémentation ;
- `TODO.md` et anciens `TODO_*` : historique, à vérifier avant de convertir en travaux actifs ;
- audit local du 2026-11-08, communiqué au coordinateur : constats à **reconfirmer** sur les SHA effectivement concernés.

Ce document n'est ni une preuve de correction ni une autorisation de fusion, de push des commits locaux, de suppression ou de déploiement.

## 2. Règles non négociables

1. **Une mission active, un agent de développement actif, une PR ouverte au plus** pour le flux coordonné, sauf accord explicite du propriétaire. La PR racine #19 existe : ne pas ouvrir une PR concurrente.
2. Codex réalise les changements autorisés ; Claude intervient pour une revue indépendante lorsqu'il est missionné ; le coordinateur définit les priorités et arbitre ; le propriétaire valide fusion, publication sensible et opérations à risque.
3. Une phase commence par un état Git horodaté : branches, SHAs, pointeurs de sous-modules, worktrees, stashes, modifications non commitées, PR et CI. Les états locaux et distants ne doivent jamais être confondus.
4. Aucun `reset --hard`, `clean -fd`, écrasement, suppression de stash, `push --force`, ajout global `git add -A` ou modification de données, secrets, volumes et déploiements sans validation spécifique.
5. Aucun push direct sur `main`. Les scripts existants susceptibles de le faire ne sont pas à lancer pendant la phase de diagnostic.
6. Une preuve est toujours associée à un SHA et un environnement. Distinguer `IMPLEMENTED`, `CI PASS`, `MERGED`, `INTEGRATION PASS`, `PROD PASS`, `PARTIAL`, `FAIL`, `NOT RUN` et `NOT IMPLEMENTED`.
7. Tests ciblés avant tests élargis ; ne pas relancer un test identique pour le même SHA sans motif. Jamais de contournement des garde-fous.
8. Un commit dans un sous-module ne met pas à jour automatiquement le pointeur Git de la racine. Ordre des changements de contrat : `GG-Shared`, consommateurs, puis pointeur racine.
9. Nettoyer uniquement les artefacts temporaires créés par la mission et identifiés sans ambiguïté. Ne pas toucher aux changements préexistants.
10. Chaque bilan inclut fichiers, SHA, état local/distant, tests, CI, limites, risque, nettoyage, PR et prochaine décision. Tableau unique des temps restant ; pas de chiffres fictifs.

## 3. Situation initiale à vérifier (non certifiée à ce jour)

L'audit local transmis le 2026-11-08 annonce : 11 commits locaux de racine et 12 de sous-modules non publiés, divergence de `main`, modifications non commitées dans `GG-Front`, test API `error-log.service.spec.ts` défaillant, terminaison Jest problématique et mémoire saturée en `--runInBand`. Il mentionne également des exports LinkedIn suivis dans l'historique.

Ces observations décrivent une autre vue Git que la PR #19. Elles ne doivent **pas** être prises comme état actuel sans réinventaire. La PR #19 sur `chore/agent-workflow-artcraft-plan` est déjà ouverte et non fusionnée au moment de ce cadrage ; son contenu doit être conservé.

Le test API aurait écrit deux lignes dans `scripts/make/logs/errors.jsonl` ignoré par Git : les conserver tant que leur origine et leur contenu ne sont pas vérifiés. Ne pas exposer de données personnelles dans les bilans.

## 4. Phases et portes de validation

### Phase 0 - Inventaire et réconciliation Git (P0, première mission)

**Portée** : racine et quatre sous-modules, plus `GG-AI` suivi directement. **Diagnostic uniquement** : pas de commit, push, checkout destructif ni suppression.

Actions :
1. Vérifier l'absence d'autre agent actif et inventorier les worktrees existants.
2. Enregistrer les branches, `HEAD`, remotes, stashes, changements suivis/non suivis, divergence `main`/remote et pointeurs via commandes en lecture seule.
3. Comparer les commits annoncés comme purement locaux aux références distantes et identifier les dépendances entre dépôts.
4. Comparer les fichiers et le SHA de la PR #19 au `main` distant et au `main` local ; ne pas tenter une fusion implicite.
5. Rechercher les risques de secrets et de données personnelles dans les éléments **susceptibles d'être poussés**, sans inclure leurs valeurs dans le rapport.
6. Proposer pour chaque dépôt l'ordre de publication, la branche cible, les prérequis CI et la méthode de retour arrière. Aucune publication avant validation du propriétaire.

Commandes indicatives, dans le bon dépôt et seulement en lecture :
```bash
git status --short --branch
git rev-parse HEAD
git branch -vv
git remote -v
git worktree list
git stash list
git submodule status
git log --oneline --decorate --graph -20
git diff --stat
git diff --cached --stat
```
Comparer aux refs déjà disponibles ; un `git fetch` peut être proposé séparément si le réseau et les remotes sont autorisés, sans mutation de branche de travail.

**Sortie** : matrice par dépôt `HEAD local | remote | ahead/behind | non commité | pointeur racine | risque | action proposée`. **Porte G0** : inventaire complet et plan de publication validé ; aucune perte ni exposition de données.

### Phase 1 - Gouvernance et revue de la PR #19 (P1)

- Réutiliser la PR #19, ne pas recréer d'AGENTS.md ni ouvrir de deuxième PR.
- Vérifier `AGENTS.md`, `CLAUDE.md` et instructions héritées ; lister les contradictions et les règles manquantes.
- Faire relire indépendamment le diff exact par Claude, en fournissant le SHA et les preuves de CI pertinentes.
- Réconcilier **seulement après G0 et autorisation** les éventuels changements locaux nécessaires.
- Préserver les documents ArtCraft et l'architecture actuelle.
- **Porte G1** : revue sans point critique non traité, CI appropriée au nouveau SHA, décision explicite du propriétaire avant fusion.

### Phase 2 - Documentation et dashboard (P1)

- Inventorier les documents existants avant toute création.
- Construire un tableau de bord unique (statut, priorité, responsable, preuve SHA/CI, blocages et temps restant).
- Compléter uniquement les manques justifiés parmi `ARCHITECTURE.md`, `DEVELOPMENT_PLAN.md`, `DEVELOPMENT_CHECKLIST.md`, `DASHBOARD.md`, `SECURITY.md`.
- Relier les `TODO_*` historiques, sans les déclarer défauts actifs sans reproduction.
- **Porte G2** : pas de duplication ni divergence avec code, sous-modules et documents en place ; revue documentaire indépendante.

### Phase 3 - Skills et garde-fous (P1)

- Réutiliser `my-skills` pour les compétences génériques ; conserver `gg-project-coordination` pour les spécificités multi-dépôts.
- Vérifier la visibilité des skills pour chaque agent et résoudre les conflits de noms sans suppression arbitraire.
- Ajouter des garde-fous explicites aux scripts Git susceptibles de pousser directement sur `main` ; vérifier les cas d'échec en environnement isolé.
- Ajouter les règles d'ignore nécessaires sans masquer des fichiers pertinents.
- **Porte G3** : aucun push direct non intentionnel sur `main`, tests des scripts en mode sans effet et aucune perte de changements locaux.

### Phase 4 - Stabilisation des tests API (P1, code sur autorisation séparée)

- Reproduire de façon isolée `error-log.service.spec.ts` ; protéger les logs réels ; créer un répertoire de test temporaire contrôlé.
- Diagnostiquer la non-terminaison Jest (handles/processus) et la saturation mémoire de `--runInBand` sans augmenter arbitrairement les limites pour masquer la cause.
- Corriger minimalement le code ou les tests lorsque la cause est prouvée.
- Rejouer tests ciblés, suite API, puis CI sur les SHAs concernés.
- **Porte G4** : tests concluants, terminaison normale, aucune écriture dans les logs réels et métriques de couverture effectivement produites.

### Phase 5 - CI, sécurité et maintenance (P2)

- Évaluer et ajouter progressivement les contrôles manquants : scan de secrets, dépendances, formatage, analyse statique, seuils de couverture et régressions.
- Déclencher les workflows adaptés lors de modifications de pointeurs de sous-modules.
- Vérifier les conditions d'accès aux dépôts privés et les droits des tokens sans afficher de secrets.
  *Mise à jour 2026-12-24 : les dépôts sont publics ; il reste à vérifier les permissions minimales du `GITHUB_TOKEN` (voir `docs/CI_CD_AUDIT.md`).*
- Examiner séparément les exports LinkedIn et leurs implications dans l'historique. Ne pas réécrire l'historique sans décision explicite.
- **Porte G5** : CI verte sur les SHA retenus, contrôles nouveaux documentés, limitations `NOT RUN` explicites et validation de sécurité.

## 5. Enchaînement multi-dépôts et PR

Le principe d'une seule PR est **séquentiel**, pas une transaction Git atomique :
1. Si un sous-module doit changer, préparer sa branche, ses tests, son commit et sa PR, après clôture/autorisation du flux précédent.
2. Après fusion autorisée et disponibilité du commit distant, mettre à jour le pointeur dans `GG-Project` au sein du prochain flux.
3. Quand un contrat change, valider d'abord `GG-Shared`, ensuite `GG-API`/`GG-Front`, enfin la racine.
4. Ne jamais affirmer que la CI du dépôt racine couvre des commits locaux non publiés ou des pointeurs différents.
5. Ne jamais fusionner la PR #19 automatiquement. Tant qu'elle reste ouverte, les nouvelles phases sont des missions de diagnostic ou sont rattachées à cette PR seulement si leur périmètre reste cohérent.

## 6. Processus opératoire d'une mission

1. **Coordinateur** : choisit exactement une phase et une cible ; définit le critère de sortie ; vérifie la PR active.
2. **Codex** : lit les règles et skills nécessaires, produit une fiche de préflight (SHA, état Git, risque), puis exécute uniquement la portée autorisée.
3. **Codex** : valide les changements avec les tests ciblés, preuves liées au SHA, audit de sécurité adapté ; prépare le bilan.
4. **Claude** : revue indépendante sur le diff et les résultats, une fois Codex inactif ; signale les problèmes P0-P3.
5. **Coordinateur** : confronte bilan, revue, CI et tableau des temps ; propose correction ou passage à la phase suivante.
6. **Propriétaire** : décide explicitement du push sensible, des opérations de déploiement et de la fusion.
7. **Codex** : après décision, exécute l'action autorisée, vérifie l'état Git et nettoie uniquement ses artefacts.
8. **Coordinateur** : met à jour le dashboard et ouvre la mission suivante, jamais en parallèle.

Gabarit de bilan :
```text
MISSION / PHASE :
PÉRIMÈTRE :
DÉPÔT(S), BRANCHE(S), SHA(S) :
RÉSULTAT ET FICHIERS :
TESTS LOCAUX :
CI (workflow + SHA) :
INTÉGRATION / DONNÉES / PRODUCTION :
RISQUES ET LIMITES :
PR ET ÉTAT DE FUSION :
NETTOYAGE :
DÉCISIONS ATTENDUES :
PROCHAINE ACTION :
```

## 7. Tableau unique des temps restant

Estimations initiales issues du cadrage et de l'audit ; **non validées et susceptibles d'être réduites** après prise en compte de la PR #19. Unités : heures, colonnes min/max/médiane regroupées conformément à la méthode GG actuelle.

| Priorité | Travail restant | Responsable | Temps restant (min / max / méd.) |
|---|---|---|---|
| P0 | Phase 0 - inventaire et réconciliation sans publication | Codex | 2 / 6 / 3 |
| P1 | Phase 1 - revue/gouvernance PR #19 | Codex puis Claude | 1,5 / 3 / 2 |
| P1 | Phase 2 - documentation et dashboard | Codex puis Claude | 4 / 8 / 6 |
| P1 | Phase 3 - skills et garde-fous | Codex puis Claude | 3,5 / 7 / 5 |
| P1 | Phase 4 - stabilisation API | Codex puis Claude | 2 / 8 / 4 |
| P2 | Phase 5 - CI et sécurité | Codex puis Claude | 3 / 6 / 4 |
| | **Total indicatif** | | **16 / 38 / 24** |

Le temps de revue et les inconnues peuvent nécessiter une réestimation. Retirer les travaux achevés ou devenus inutiles après chaque porte.

## 8. Décisions restant au propriétaire

- Autorisation de publier les commits locaux, après inventaire et vérification de confidentialité.
- Validation du devenir et de la fusion de la PR #19.
- Autorisation distincte pour les corrections applicatives de phase 4.
- Décision sur les exports LinkedIn et éventuelle réécriture de l'historique.
- Choix ultérieur d'un pilote ArtCraft (PdfCraft, WordCraft ou aucun) ; aucun téléchargement ni développement tant que ce choix n'a pas été formulé.

**Action suivante** : mission Phase 0 en lecture seule, avec bilan et matrice des cinq dépôts ; ne pas commencer les phases 1 à 5 avant la porte correspondante.
