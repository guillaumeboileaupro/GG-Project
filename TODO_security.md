# TODO sécurité

> Note de suivi:
> ce fichier reste un résumé court.
> L'état réel prioritaire est désormais maintenu dans `TODO_SECURITE_GG_PROJECT.md`, section `État réel observé au 2026-07-08`.

## Etat actuel

Il n'y a pas de vrai `TODO`/`FIXME` dans les tests du `personal-cloud-api`. J'ai aussi vérifié qu'il n'y a pas de tests désactivés (`it.skip`, `test.todo`, etc.).

La suite actuelle est saine: `24` suites, `310` tests, tout passe avec `npm test -- --runInBand`.

Le fichier ouvert [current-user.decorator.spec.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/current-user.decorator.spec.ts) est déjà couvert et vert.

## Ce que ça veut dire

Le backlog test n'est pas écrit en commentaires, il est dans les zones non couvertes. En regardant les fichiers importants (`service/controller/guard/middleware/util/...`), j'en compte `110`, et seulement `10` ont un `*.spec.ts` adjacent.

Les domaines les moins couverts en volume sont :

- `mail`: `17` fichiers sans spec
- `notes`: `12`
- `settings`: `7`
- `common`: `7`
- `admin`: `7`
- `photos`: `7`

Point important: la couverture actuelle n'est pas globale, parce que [jest.config.js](/home/gboileau/GG-Project/personal-cloud-api/jest.config.js) n'a pas de `collectCoverageFrom`. Le rapport de couverture ne montre donc surtout que les fichiers déjà touchés par les tests existants.

## Recommandation

Si on veut avancer proprement, ordre conseillé :

### Sécurité / auth / accès

- [security.middleware.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/security.middleware.ts)
- guards/strategies auth encore non testés
- [users.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/users/users.service.ts)
- [admin.controller.ts](/home/gboileau/GG-Project/personal-cloud-api/src/admin/admin.controller.ts)

### Services sensibles

- [vault.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/vault/vault.service.ts)
- [vaultwarden-bridge.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/vault/vaultwarden-bridge.service.ts)
- [mail/google.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/mail/google.service.ts)
- [public-contact.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/public-contact/public-contact.service.ts)

### Fonctionnel produit

- [notes.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/notes/notes.service.ts)
- [photos.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/photos/photos.service.ts)
- [drive.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/drive/drive.service.ts)
- [shares.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/shares/shares.service.ts)

## Avis

Commencer par [security.middleware.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/security.middleware.ts) puis un service critique parmi `vault` ou `mail`, avant d'attaquer `notes` / `photos` / `drive`.

## Suite possible

- sortir une shortlist précise de `5` fichiers à tester en premier
- commencer directement par écrire les tests du premier bloc
