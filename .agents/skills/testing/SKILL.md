# Skill Testing

Utiliser ce skill pour toute modification fonctionnelle, bugfix, script, infra ou comportement utilisateur.

## Règles

- Toute modification fonctionnelle doit avoir un test adapté ou une justification claire.
- Un bug corrigé doit être couvert par un test de non-régression quand c'est faisable.
- Ne pas lancer une suite lourde si un test ciblé suffit à valider la demande.
- Ne pas prétendre qu'une validation a été faite si elle ne l'a pas été.

## Validation minimale

Choisir selon la zone:

- shell: `bash -n <script>`
- Python: test ciblé, import minimal ou commande de lancement
- infra: `make doctor` ou `docker ps`
- sécurité: `make security-audit` si disponible
- environnement: `make env-audit` si des variables changent
- frontend/backend: test pertinent ou vérification manuelle documentée

## Compte rendu

Toujours préciser:

- tests exécutés
- résultats
- tests non exécutés
- raison des limites
