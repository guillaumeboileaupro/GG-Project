# Skill Code Review

Utiliser ce skill avant de livrer une modification ou pour relire un changement existant.

## Points à vérifier

- Le changement répond exactement à la demande.
- Le diff est minimal et lisible.
- Aucun secret, token ou fichier `.env` n'est ajouté.
- Les services optionnels restent optionnels.
- Les données utilisateur et volumes ne sont pas supprimés ou réinitialisés.
- Les commandes documentées restent cohérentes.
- Les tests ou validations sont adaptés à la zone touchée.

## Questions de revue

- Est-ce que le changement casse un usage local simple ?
- Est-ce qu'il augmente l'exposition réseau ?
- Est-ce qu'il introduit une dépendance inutile ?
- Est-ce qu'il modifie la production sans validation explicite ?
- Est-ce qu'un utilisateur peut comprendre quoi faire en cas d'erreur ?

## Sortie attendue

La revue doit conclure avec:

- OK / à corriger
- risques
- validations faites
- validations restantes
