# Backup / Restore Scope

Cette note décrit le périmètre exact des commandes :

- `make backup-create`
- `make backup-restore-test`
- `make backup-restore-volume-test`

## Ce qui est sauvegardé

`make backup-create` produit un snapshot horodaté sous :

```text
docs/backups/<UTC_TIMESTAMP>/
```

Contenu sauvegardé :

1. `mongo.archive.gz`
   - dump logique Mongo via `mongodump --archive --gzip`
2. `${PROJECT}_storage_data.tar.gz`
3. `${PROJECT}_storage_disk1.tar.gz`
4. `${PROJECT}_storage_disk2.tar.gz`
5. `${PROJECT}_vaultwarden_data.tar.gz`
6. `manifest.txt`
7. `SHA256SUMS`

## Ce qui n'est pas sauvegardé

Le snapshot courant ne sauvegarde pas :

1. `traefik_acme`
2. les volumes Mailu
3. Redis runtime
4. les images Docker
5. les conteneurs en cours d'execution
6. les fichiers `.env`
7. l'etat OS / firewall / cron de l'hote

## Restauration testee actuellement

`make backup-restore-test` est un smoke-test non destructif.

Validation runtime observee les `2026-07-09` et `2026-07-12` :

1. `make backup-create` a produit un snapshot complet avec `mongo.archive.gz`, `gg-project_storage_data.tar.gz`, `gg-project_storage_disk1.tar.gz`, `gg-project_storage_disk2.tar.gz` et `gg-project_vaultwarden_data.tar.gz` ;
2. `make backup-restore-test` a valide `SHA256SUMS`, l'integrite des archives volume et une restauration Mongo dans `restore_smoke_<timestamp>` avant suppression de cette base.
3. `make backup-restore-volume-test` restaure les archives volume sur un emplacement temporaire separe et compare les chemins archives/restaures sans toucher aux volumes actifs.

Ce qu'il fait :

1. verifie `SHA256SUMS` si present ;
2. verifie l'integrite des archives `.tar.gz` avec `tar -tzf` ;
3. restaure le dump Mongo dans une base temporaire `restore_smoke_<timestamp>` ;
4. execute `db.stats()` sur cette base temporaire ;
5. supprime ensuite cette base temporaire.

Ce qu'il ne fait pas :

1. il ne remplace pas la base Mongo de production ;
2. il n'ecrase aucun volume de stockage ;
3. il ne restaure pas `storage_data`, `storage_disk1`, `storage_disk2` ou `vaultwarden_data` sur les volumes actifs.

## Restauration volume sur emplacement separe

`make backup-restore-volume-test` est un test de restauration non destructif pour les archives volume.

Ce qu'il fait :

1. verifie `SHA256SUMS` si present ;
2. extrait chaque archive `.tar.gz` dans un repertoire temporaire dedie ;
3. compare la liste des chemins archives avec la liste des chemins restaures ;
4. supprime ensuite le repertoire temporaire, sauf avec `KEEP_RESTORE_DIR=1`.

Ce qu'il ne fait pas :

1. il ne recree aucun volume Docker actif ;
2. il ne remonte aucun service ;
3. il ne copie rien dans `storage_data`, `storage_disk1`, `storage_disk2` ou `vaultwarden_data` actifs.

## Garantie de non-destruction

Le script `backup_restore_test.sh` force une base de test prefixee par `restore_smoke_` et refuse toute cible qui pourrait correspondre a la base applicative.

## Limite actuelle

Le repo dispose d'un test de restauration Mongo non destructif et d'une verification d'integrite des archives volume, mais pas encore d'une restauration volume automatisee sur un emplacement separe.
