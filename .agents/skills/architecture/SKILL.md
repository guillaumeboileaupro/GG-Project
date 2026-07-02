# Skill Architecture

Utiliser ce skill pour toute tâche qui touche à l'organisation du monorepo, aux frontières entre services ou aux flux entre frontend, backend, infra et services IA.

## Monorepo

Le dépôt racine orchestre:

- `personal-cloud-infra`
- `personal-cloud-api`
- `personal-cloud-front`
- `personal-cloud-ai`
- `personal-cloud-shared`
- `scripts`

La racine doit rester le point d'entrée opérationnel.

## Principes

- Préserver les frontières entre services.
- Ne pas transformer un service optionnel en dépendance obligatoire.
- Préférer une architecture simple à une couche abstraite inutile.
- Garder les changements réversibles et faciles à auditer.
- Ne pas modifier le comportement utilisateur au-delà de la demande.

## Avant modification

Identifier:

- le service concerné
- les dépendances runtime touchées
- les commandes impactées
- le scénario utilisateur minimal à préserver

## Après modification

Documenter toute évolution de flux, de commande ou de variable d'environnement.
