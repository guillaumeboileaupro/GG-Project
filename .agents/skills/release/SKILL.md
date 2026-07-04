---
name: release
description: Guidance for preparing releases, deployments, and delivery reports.
---

# Skill Release

Utiliser ce skill pour préparer une livraison, une version, un déploiement ou une modification qui doit être communiquée proprement.

## Préparation

- Identifier les fichiers modifiés et le périmètre réel.
- Vérifier les migrations, variables d'environnement et dépendances.
- Séparer les changements fonctionnels, infra, sécurité et documentation si nécessaire.
- Ne pas inclure de changement opportuniste non demandé.

## Checklist

- Tests pertinents exécutés ou limites documentées.
- Documentation mise à jour si une commande ou variable change.
- Aucun secret ou fichier local sensible.
- Comportement local simple préservé.
- Services optionnels non rendus obligatoires.
- Risques et rollback possibles identifiés.

## Compte rendu

Inclure:

- résumé du changement
- raison
- validation
- risques
- actions restantes avant production si applicable
