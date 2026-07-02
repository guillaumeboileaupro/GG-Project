# Skill Sécurité

Utiliser ce skill pour toute tâche liée aux secrets, variables d'environnement, authentification, réseau, exposition de ports, permissions, stockage ou production.

## Règles strictes

- Ne jamais exposer, afficher ou commiter de secret réel.
- Ne jamais ajouter `.env`, `.env.local`, `.env.prod` ou un token au dépôt.
- Préférer les exemples documentés avec des valeurs factices.
- Tout changement qui augmente l'exposition réseau doit être justifié.
- Ne pas contourner silencieusement une protection.
- Ne pas rendre un service optionnel obligatoire sans raison claire.

## Environnement

- Les valeurs locales peuvent rester adaptées au développement.
- En production, conserver une logique compatible avec `FORCE_HTTPS=true`.
- Les secrets JWT, session et refresh doivent rester robustes.

## Validation

Si la modification touche la sécurité, exécuter ou demander l'exécution de:

- `make security-audit` si la stack est disponible
- `make env-audit` si des variables d'environnement changent
- une revue manuelle des fichiers modifiés pour vérifier l'absence de secrets
