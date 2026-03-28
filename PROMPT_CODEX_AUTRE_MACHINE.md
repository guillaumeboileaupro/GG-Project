Copie le projet `GG-Project` depuis la machine source vers cette machine et rends-le demarrable ici, sans regenerer les secrets et sans inventer de configuration.

Contraintes obligatoires:

- n'invente aucun fichier `.env.example`
- ne regenere aucun secret
- utilise uniquement les vrais fichiers deja copies depuis la machine source
- considere `README_AUTRE_MACHINE.md` comme la procedure de reference
- n'ajoute pas les secrets dans Git
- ne modifie pas le code applicatif sauf si un blocage de migration l'exige vraiment

Ce que tu dois faire:

1. Verifier que le repo est bien present a:
   `/home/guillaume/Documents/Private/GG-Project`

2. Verifier que ces fichiers existent et les conserver tels quels:
   - `personal-cloud-infra/.env`
   - `personal-cloud-infra/.env.local`
   - `personal-cloud-infra/.env.prod`
   - `personal-cloud-api/.env`

3. Lire `README_AUTRE_MACHINE.md` puis executer la restauration de migration documentee dedans.

4. Restaurer les archives de volumes depuis le dossier `docs/migration/<timestamp>/` copie depuis la machine source.

5. Demarrer la stack appropriee:
   - `make up` pour le mode local
   - `make up-prod` pour le mode prod

6. Verifier au minimum:
   - `make doctor`
   - `make env-share-verify`
   - `docker ps --format '{{.Names}}' | rg '^gg-project_'`

7. Confirmer explicitement:
   - si Mongo est present et exploitable
   - si les fichiers utilisateur sont recuperes
   - si Vaultwarden retrouve ses donnees
   - si le front et l'API repondent

8. Si une etape bloque, decrire precisement:
   - la commande executee
   - l'erreur exacte
   - le plus petit correctif necessaire

Livrable attendu:

- un etat final binaire: `migration reussie` ou `migration incomplete`
- la liste des actions executees
- les verifications passees
- les blocages restants s'il y en a
