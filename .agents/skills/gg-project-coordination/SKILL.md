---
name: gg-project-coordination
description: Coordonner une modification traversant GG-Project et ses sous-modules sans déplacer les responsabilités, perdre un pointeur Git ni confondre preuves locales, CI et intégration.
---

# Coordination GG-Project

Utiliser ce skill pour une mission touchant le dépôt racine ou plusieurs composants.

## Invariants locaux

- Le dépôt racine orchestre quatre sous-modules indépendants : `GG-API`, `GG-Front`, `GG-Shared`, `GG-Infra`. `GG-AI` est suivi directement et reste optionnel.
- Inspecter l'état Git dans la racine et chaque sous-module concerné. Préserver tout changement local et toute branche existante.
- Un commit de sous-module n'est intégré au coordinateur qu'après commit explicite de son pointeur dans la racine.
- Construire `GG-Shared` avant `GG-API` ou `GG-Front` lorsqu'un contrat change.
- Ne pas déplacer les responsabilités définies dans le `AGENTS.md` racine.

## Preuves

- Réutiliser la CI d'un SHA exact tant que les pointeurs et fichiers couverts n'ont pas changé.
- Qualifier séparément tests locaux, CI racine, validation Compose, intégration et données/matériel réels.
- Un TODO historique devient un travail actif seulement après vérification du code, de la CI ou d'une exigence actuelle du propriétaire.

## Livraison

Une mission transversale produit au maximum une PR coordonnée sauf dérogation. Elle liste les SHA des composants, les pointeurs racine, les contrôles exécutés, les éléments `NOT RUN` et les décisions du propriétaire encore nécessaires.
