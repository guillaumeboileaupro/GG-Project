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
   - `GG-Infra/.env`
   - `GG-Infra/.env.local`
   - `GG-Infra/.env.prod`
   - `GG-API/.env`

3. Lire `README_AUTRE_MACHINE.md` puis executer la restauration de migration documentee dedans.

   > **Depuis le 2026-12-24 :** les archives de `docs/migration/` ne sont plus versionnées
   > (elles contenaient des données réelles). Les transférer hors Git, chiffrées
   > (par exemple via `make env-share-pack`), puis les placer localement dans
   > `docs/migration/<horodatage>/` avant de suivre la procédure ci-dessous.

4. Verifier que le dossier de migration complet existe et contient bien les 10 archives requises:
   - `docs/migration/20260328T124801Z/gg-project_mongo_data.tar.gz`
   - `docs/migration/20260328T124801Z/gg-project_storage_data.tar.gz`
   - `docs/migration/20260328T124801Z/gg-project_storage_disk1.tar.gz`
   - `docs/migration/20260328T124801Z/gg-project_storage_disk2.tar.gz`
   - `docs/migration/20260328T124801Z/gg-project_vaultwarden_data.tar.gz`
   - `docs/migration/20260328T124801Z/gg-project_traefik_acme.tar.gz`
   - `docs/migration/20260328T124801Z/gg-project_mail_data.tar.gz`
   - `docs/migration/20260328T124801Z/gg-project_mail_state.tar.gz`
   - `docs/migration/20260328T124801Z/gg-project_mail_logs.tar.gz`
   - `docs/migration/20260328T124801Z/gg-project_mail_filter.tar.gz`

5. Restaurer les archives de volumes depuis le dossier `docs/migration/20260328T124801Z`.

5.1. Apres restauration des volumes, corriger explicitement les permissions du storage avant de lancer l'application:
   - `docker run --rm -v gg-project_storage_data:/data alpine sh -c 'chown -R 1001:1001 /data'`
   - `docker run --rm -v gg-project_storage_disk1:/data alpine sh -c 'chown -R 1001:1001 /data'`
   - `docker run --rm -v gg-project_storage_disk2:/data alpine sh -c 'chown -R 1001:1001 /data'`
   - considere cette etape comme obligatoire pour eviter `Permission denied` / `EACCES` sur le storage

6. Demarrer la stack appropriee:
   - `make up` pour le mode local
   - `make up-prod` pour le mode prod

7. Verifier au minimum:
   - `make doctor`
   - `make env-share-verify`
   - `docker ps --format '{{.Names}}' | rg '^gg-project_'`

8. Si `make up` echoue avec `storage-perms` et `exec /bin/sh: operation not permitted`, ne classe pas ca comme archive manquante:
   - considere ca comme un probleme runtime Docker de la machine cible
   - confirme d'abord que les 10 archives de l'etape 4 sont bien presentes
   - confirme que l'etape 5.1 a bien ete executee
   - puis decris ce blocage comme un probleme de politique/runtime Docker local

9. Confirmer explicitement:
   - si Mongo est present et exploitable
   - si les fichiers utilisateur sont recuperes
   - si Vaultwarden retrouve ses donnees
   - si le front et l'API repondent

10. Si une etape bloque, decrire precisement:
   - la commande executee
   - l'erreur exacte
   - le plus petit correctif necessaire

11. Si le storage ne marche pas, verifier en priorite que l'etape 5.1 a bien ete executee avant tout autre diagnostic.

Livrable attendu:

- un etat final binaire: `migration reussie` ou `migration incomplete`
- la liste des actions executees
- les verifications passees
- les blocages restants s'il y en a
