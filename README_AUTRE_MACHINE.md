# Migration GG-Project vers une autre machine

Objectif: recopier tout ce qui permet a `GG-Project` de tourner sur cette machine vers une autre machine, sans passer par Git pour les secrets.

## Ce qu'il faut emporter

Dossier de travail complet a recopier tel quel:

- `/home/guillaume/Documents/Private/GG-Project`

Fichiers `.env` detectes sur cette machine:

- `personal-cloud-infra/.env`
- `personal-cloud-infra/.env.local`
- `personal-cloud-infra/.env.prod`
- `personal-cloud-api/.env`

Conteneurs `gg-project_*` detectes comme actifs:

- `gg-project_dozzle`
- `gg-project_api`
- `gg-project_worker`
- `gg-project_docker_proxy`
- `gg-project_photo_ai`
- `gg-project_vaultwarden`
- `gg-project_front`

Volumes Docker `gg-project_*` a emporter:

- `gg-project_mongo_data`
- `gg-project_storage_data`
- `gg-project_storage_disk1`
- `gg-project_storage_disk2`
- `gg-project_vaultwarden_data`
- `gg-project_traefik_acme`
- `gg-project_mail_data`
- `gg-project_mail_state`
- `gg-project_mail_logs`
- `gg-project_mail_filter`

Volumes historiques detectes sur la machine. Ils ne sont pas ceux du projet actif, mais archivez-les aussi si vous voulez zero perte:

- `personal-cloud-infra_mail_data`
- `personal-cloud-infra_mail_filter`
- `personal-cloud-infra_mail_logs`
- `personal-cloud-infra_mail_state`
- `personal-cloud-infra_mongo_data`
- `personal-cloud-infra_storage_data`
- `personalcloud_mongo_data`

Des backups existent deja dans `docs/backups/`, mais il faut en refaire un juste avant la migration.

Le dossier de migration complet prepare sur cette machine est:

- `docs/migration/20260328T124801Z`

Il doit contenir ces 10 archives:

- `gg-project_mongo_data.tar.gz`
- `gg-project_storage_data.tar.gz`
- `gg-project_storage_disk1.tar.gz`
- `gg-project_storage_disk2.tar.gz`
- `gg-project_vaultwarden_data.tar.gz`
- `gg-project_traefik_acme.tar.gz`
- `gg-project_mail_data.tar.gz`
- `gg-project_mail_state.tar.gz`
- `gg-project_mail_logs.tar.gz`
- `gg-project_mail_filter.tar.gz`

## Ordre a respecter sur la machine source

1. Placez-vous dans le repo:

```bash
cd /home/guillaume/Documents/Private/GG-Project
```

2. Tentez d'abord le backup logique existant:

```bash
make backup-create
make backup-restore-test
```

Sur cette machine, le script peut echouer avec:

```text
Mongo container not running: gg-project_mongo
```

Si ce message apparait, ne bloquez pas la migration: passez directement a l'export brut des volumes a l'etape suivante. Pour cette machine, l'export brut des volumes est obligatoire pour Mongo.

3. Arretez la stack pour figer les volumes avant copie brute:

```bash
make down
```

Si c'est la stack de prod qui tourne sur cette machine, utilisez a la place:

```bash
make down-prod
```

4. Archivez tous les volumes actifs `gg-project_*` dans un dossier date:

```bash
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
EXPORT_DIR="/home/guillaume/Documents/Private/GG-Project/docs/migration/${STAMP}"
mkdir -p "${EXPORT_DIR}"

for volume in \
  gg-project_mongo_data \
  gg-project_storage_data \
  gg-project_storage_disk1 \
  gg-project_storage_disk2 \
  gg-project_vaultwarden_data \
  gg-project_traefik_acme \
  gg-project_mail_data \
  gg-project_mail_state \
  gg-project_mail_logs \
  gg-project_mail_filter
do
  docker run --rm \
    -v "${volume}:/volume:ro" \
    -v "${EXPORT_DIR}:/backup" \
    alpine:3.20 \
    sh -lc "cd /volume && tar -czf /backup/${volume}.tar.gz ."
done
```

5. Si vous voulez aussi sauver les anciens volumes detectes sur cette machine:

```bash
for volume in \
  personal-cloud-infra_mail_data \
  personal-cloud-infra_mail_filter \
  personal-cloud-infra_mail_logs \
  personal-cloud-infra_mail_state \
  personal-cloud-infra_mongo_data \
  personal-cloud-infra_storage_data \
  personalcloud_mongo_data
do
  docker volume inspect "${volume}" >/dev/null 2>&1 || continue
  docker run --rm \
    -v "${volume}:/volume:ro" \
    -v "${EXPORT_DIR}:/backup" \
    alpine:3.20 \
    sh -lc "cd /volume && tar -czf /backup/${volume}.tar.gz ."
done
```

6. Copiez le workspace complet vers l'autre machine. Cela recopie aussi les `.env` tels quels.

Par reseau:

```bash
rsync -a /home/guillaume/Documents/Private/GG-Project/ UTILISATEUR@AUTRE_MACHINE:/home/guillaume/Documents/Private/GG-Project/
```

Si vous preferez un disque externe, copiez tout le dossier `/home/guillaume/Documents/Private/GG-Project` puis recopiez-le au meme endroit sur l'autre machine.

7. Copiez aussi le dossier de migration cree a l'etape 4 s'il n'est pas deja inclus dans la copie precedente:

```bash
rsync -a "${EXPORT_DIR}/" UTILISATEUR@AUTRE_MACHINE:"${EXPORT_DIR}/"
```

## Ordre a respecter sur la machine cible

1. Placez le repo au meme chemin si possible:

```bash
cd /home/guillaume/Documents/Private/GG-Project
```

2. Verifiez que les fichiers `.env` sont bien presents et ne les regenerez pas:

```bash
ls -l personal-cloud-infra/.env personal-cloud-infra/.env.local personal-cloud-infra/.env.prod personal-cloud-api/.env
```

3. Verifiez d'abord que les 10 archives de migration sont bien presentes:

```bash
ls -lh \
  docs/migration/20260328T124801Z/gg-project_mongo_data.tar.gz \
  docs/migration/20260328T124801Z/gg-project_storage_data.tar.gz \
  docs/migration/20260328T124801Z/gg-project_storage_disk1.tar.gz \
  docs/migration/20260328T124801Z/gg-project_storage_disk2.tar.gz \
  docs/migration/20260328T124801Z/gg-project_vaultwarden_data.tar.gz \
  docs/migration/20260328T124801Z/gg-project_traefik_acme.tar.gz \
  docs/migration/20260328T124801Z/gg-project_mail_data.tar.gz \
  docs/migration/20260328T124801Z/gg-project_mail_state.tar.gz \
  docs/migration/20260328T124801Z/gg-project_mail_logs.tar.gz \
  docs/migration/20260328T124801Z/gg-project_mail_filter.tar.gz
```

Si une archive manque, la migration est incomplete.

4. Restaurez les volumes archives:

```bash
EXPORT_DIR="/home/guillaume/Documents/Private/GG-Project/docs/migration/LE_TIMESTAMP_COPIE"

for volume in \
  gg-project_mongo_data \
  gg-project_storage_data \
  gg-project_storage_disk1 \
  gg-project_storage_disk2 \
  gg-project_vaultwarden_data \
  gg-project_traefik_acme \
  gg-project_mail_data \
  gg-project_mail_state \
  gg-project_mail_logs \
  gg-project_mail_filter
do
  docker volume create "${volume}" >/dev/null
  docker run --rm \
    -v "${volume}:/volume" \
    -v "${EXPORT_DIR}:/backup:ro" \
    alpine:3.20 \
    sh -lc "cd /volume && tar -xzf /backup/${volume}.tar.gz"
done
```

5. Corrigez systematiquement les permissions du stockage restaure avant de redemarrer.

Le restore des archives peut laisser les volumes `storage_*` avec des fichiers possedes par `root`. L'API tourne en utilisateur non root sur l'autre machine, donc sinon vous risquez un `Permission denied` / `EACCES` sur le storage.

Commandes a lancer:

```bash
docker run --rm -v gg-project_storage_data:/data alpine sh -c 'chown -R 1001:1001 /data'
docker run --rm -v gg-project_storage_disk1:/data alpine sh -c 'chown -R 1001:1001 /data'
docker run --rm -v gg-project_storage_disk2:/data alpine sh -c 'chown -R 1001:1001 /data'
```

6. Si vous restaurez aussi les anciens volumes:

```bash
for volume in \
  personal-cloud-infra_mail_data \
  personal-cloud-infra_mail_filter \
  personal-cloud-infra_mail_logs \
  personal-cloud-infra_mail_state \
  personal-cloud-infra_mongo_data \
  personal-cloud-infra_storage_data \
  personalcloud_mongo_data
do
  [ -f "${EXPORT_DIR}/${volume}.tar.gz" ] || continue
  docker volume create "${volume}" >/dev/null
  docker run --rm \
    -v "${volume}:/volume" \
    -v "${EXPORT_DIR}:/backup:ro" \
    alpine:3.20 \
    sh -lc "cd /volume && tar -xzf /backup/${volume}.tar.gz"
done
```

7. Si vous demarrez en local, ajoutez les entrees hosts:

```bash
echo '127.0.0.1 api.localhost app.localhost logs.localhost traefik.localhost mail.localhost vault.localhost' | sudo tee -a /etc/hosts
```

8. Redemarrez la stack:

Mode local:

```bash
make up
```

Mode prod:

```bash
make up-prod
```

9. Verifiez que la machine cible voit bien le projet:

```bash
make doctor
make env-share-verify
docker ps --format '{{.Names}}' | rg '^gg-project_'
```

Si le storage echoue encore, relancez en priorite les trois commandes `chown -R 1001:1001` ci-dessus, puis redemarrez.

Si `make up` echoue avec `storage-perms` et `exec /bin/sh: operation not permitted`, ce n'est pas un probleme d'archives manquantes. Cela indique un blocage runtime Docker sur la machine cible. Dans ce cas:

- gardez les archives restaurees
- gardez les commandes `chown -R 1001:1001` executees
- diagnostiquez la politique Docker de la cible
- puis relancez le demarrage

## Controle final avant suppression de la machine source

Ne supprimez pas la machine source tant que ces points ne sont pas vrais:

- le front repond sur `http://app.localhost` en local ou sur le domaine cible en prod
- l'API repond
- les fichiers utilisateur sont visibles
- Vaultwarden retrouve ses donnees
- Mongo contient bien les comptes et donnees attendues
- les fichiers `.env` sur la cible sont exactement ceux de la source
- les volumes `gg-project_*` existent sur la cible
