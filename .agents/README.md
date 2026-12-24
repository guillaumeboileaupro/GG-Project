# Agents skills pour GG-Project

Ce dossier complète `AGENT.md` sans le remplacer.

`AGENT.md` reste la source principale pour les règles globales du dépôt. Les fichiers `SKILL.md` décrivent des compétences ciblées qu'un agent doit charger seulement quand la tâche touche le domaine concerné.

## Règle d'utilisation

Avant une modification, lire:

1. `AGENT.md`
2. le ou les `SKILL.md` pertinents
3. les fichiers réellement concernés par la tâche

Ne pas appliquer un skill hors contexte. Une règle spécialisée ne doit jamais contourner une règle globale de sécurité, de validation ou de non-destruction.

## Skills disponibles

- `architecture`: organisation du monorepo et frontières entre services
- `security`: secrets, exposition réseau, durcissement local/prod
- `git`: discipline Git et commits
- `python`: conventions Python, `uv`, qualité de code
- `docker`: Docker Compose, daemon système, démarrage local
- `testing`: validation minimale et non-régression
- `documentation`: README, commentaires utiles, documentation de workflow
- `code-review`: revue de changements avant livraison
- `release`: préparation de changements livrables
- `gg-project-coordination`: invariants des sous-modules, pointeurs Git et preuves transversales
