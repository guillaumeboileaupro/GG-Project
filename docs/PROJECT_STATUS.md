# État du projet GG-Project

Bilan au 25 décembre 2026, à la fin de la mission « Stabilisation et qualification après publication » (T01 à T15). Le suivi vivant est dans `TODO.md`.

## Synthèse

| Critère de fin de mission | État | Preuve |
| --- | --- | --- |
| Cinq dépôts synchronisés sans perte de travail | Atteint | Sauvegarde T01 hors dépôt ; travaux non publiés restaurés (GG-Project#23, GG-API#5, GG-Front#6, GG-Shared#1, GG-Infra#5) |
| Historiques sensibles non réintroduits | Atteint | Travail dans un clone neuf, sans `git pull` depuis l'ancien clone ni force push |
| Workflows GitHub Actions verts | Atteint | Monorepo CI et CV Agent API verts sur `main` à `abd1192`, Compose smoke test vert à `48a71ec`. Les échecs intermittents de `nest build` par manque de mémoire sont corrigés par GG-Project#37 (tas de 4 Go), fusionnée en `30a229a` |
| Tests obligatoires | Atteint | API 513/513, front 504/504, Shared 5/5, test de pile 26/26 (`docs/TEST_REPORT.md`) |
| Diagnostics optionnels non bloquants | Atteint | Artefacts produits seulement en cas d'échec, conservés 3 jours (GG-Project#27) |
| Installable depuis un environnement vierge | Atteint pour la pile de démonstration | Clone anonyme récursif, build, test de pile (`docs/INSTALLATION.md`) |
| Dépendances aux jetons personnels supprimées | Atteint | Sous-modules anonymes en HTTPS ; secret `SUBMODULES_PAT` supprimé ; jetons révoqués |
| Sous-modules cohérents | Atteint | Pointeurs de `main` : GG-API `1ce3aa3`, GG-Front `552bc45`, GG-Shared `10e44f5`, GG-Infra `fc45269` |
| Trois PR historiques traitées | Atteint | #20 et #21 fusionnées ; le contenu de #19 a été repris par #29, fusionnée, puis #19 a été fermée avec l'accord du propriétaire (ainsi que #24, rendue inutile par #25) |
| Documentation conforme au code | Atteint pour les documents mis à jour | `docs/ARCHITECTURE.md`, `INSTALLATION.md`, `CI_CD_AUDIT.md`, `AGENTS.md`, `CLAUDE.md`. Le README de GG-Infra reste à mettre à jour (backlog B-INF-03) |
| Matrice fonctionnelle complète | Atteint | 40 fonctions : 4 PASS, 20 PARTIAL, 10 NOT RUN, 6 BLOCKED, 0 FAIL (`docs/FUNCTIONAL_MATRIX.md`) |
| Travaux futurs priorisés | Atteint | `docs/DEVELOPMENT_BACKLOG.md`, `DEV_PLAN.md` |
| Limites et blocages documentés | Atteint | Sections ci-dessous |

## Ce qui fonctionne et est prouvé

- Build et tests unitaires des trois composants TypeScript sur un clone vierge.
- Démarrage de la pile de production (Traefik, front, API, MongoDB, Redis) avec des données synthétiques. Le parcours inscription, approbation, connexion et session fonctionne, ainsi que la politique d'origine, les en-têtes de sécurité et la persistance après redémarrage.
- Six défauts d'infrastructure, qui empêchaient la pile de démarrer ou de servir le front, ont été corrigés (GG-Infra#7 à #12).

## Limites connues

- **Couverture.** L'objectif de 95 % n'est pas atteint : API 44,55 % en statements ; front 98,8 % sur les seuls fichiers instrumentés, la moitié de `src` n'étant pas mesurée ; GG-AI sans test.
- **Fonctions non prouvées.** Les fonctions dépendant de Google, LinkedIn ou d'une clé météo sont **BLOCKED**. Dix fonctions n'ont aucun test.
- **Images non construites.** L'image PWA, l'APK Android, GG-AI et Mailu n'ont pas été construits ni démarrés.
- **Pile locale.** La pile locale du propriétaire n'a pas été modifiée. Ses images ont six mois, et son Traefik v3.0 est incompatible avec Docker Engine 29 : il faut la reconstruire après mise à jour.
- **Aucun déploiement** en production n'a été fait.

## Blocages du propriétaire

Les blocages sont listés en P0 dans `docs/DEVELOPMENT_BACKLOG.md` et `docs/SECURITY_PUBLICATION_AUDIT.md` :

- rotation des identifiants restants ;
- activation du secret scanning ;
- décision sur la purge de l'historique de GG-Project ;
- évaluation RGPD ;
- choix entre `AGENT.md` et `AGENT_GG_PROJECT_UPDATED.md` ;
- sort de `GG-API/src/acl/`.
