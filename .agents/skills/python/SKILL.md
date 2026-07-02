# Skill Python

Utiliser ce skill pour toute tâche qui touche au backend Python, aux scripts Python, aux dépendances ou à l'outillage Python.

## Standards

- Respecter PEP 8.
- Garder des fonctions et classes courtes, nommées clairement.
- Éviter les abstractions prématurées.
- Préférer un changement minimal et testable.
- Ne pas ajouter de dépendance sans justification.

## Dépendances

- Préférer `uv` pour les workflows Python quand le projet concerné l'utilise ou peut l'utiliser proprement.
- Ne pas mélanger plusieurs gestionnaires de dépendances sans raison explicite.
- Ne pas mettre à jour massivement les dépendances pour corriger un problème local ciblé.

## Validation

Selon le changement:

- exécuter les tests pertinents
- vérifier l'import ou le lancement minimal du module modifié
- vérifier le format/lint si l'outillage existe
- documenter ce qui n'a pas pu être exécuté
