# Storage Path Resolution

Cette note documente la règle de résolution de chemin utilisée par le backend pour éviter le path traversal, les accès croisés entre utilisateurs et les lectures hors volume.

## Règle unique

Le backend ne travaille jamais à partir d'un chemin disque brut fourni par le client.

Toute entrée utilisateur est d'abord ramenée à une forme relative et contrôlée, puis résolue à partir d'une racine maîtrisée par l'application.

Concrètement, les chemins suivants sont rejetés :

- chemins absolus Unix, par exemple `/etc/passwd` ;
- chemins absolus Windows, par exemple `C:\temp\file.txt` ;
- segments `..` ;
- symlinks rencontrés pendant les opérations fichier ;
- toute résolution finale qui sortirait de la racine attendue.

## Modèle 1: module `files`

Référence : [files.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/files/files.service.ts)

Le module `files` travaille dans un espace par utilisateur sous `STORAGE_ROOT`, typiquement :

```text
/data/<userId>/...
```

Règle :

1. le chemin demandé est normalisé comme chemin relatif ;
2. l'identifiant utilisateur sert à calculer une racine dédiée ;
3. le chemin final est résolu sous cette racine ;
4. si le chemin final sort de la racine utilisateur, la requête est rejetée.

Effet de sécurité :

- un utilisateur ne peut pas lire ou écrire dans le dossier d'un autre ;
- un chemin fourni par le client ne peut pas remonter au-dessus de sa racine.

## Modèle 2: modules `storage`, `drive`, `photos`, `shares`

Références :

- [storage.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/storage/storage.service.ts)
- [storage-path.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/storage-path.ts)
- [storage-volumes.ts](/home/gboileau/GG-Project/personal-cloud-api/src/common/storage-volumes.ts)
- [drive.service.ts](/home/gboileau/GG-Project/personal-cloud-api/src/drive/drive.service.ts)

Ici, l'application manipule un couple :

- `volumeId` : volume logique configuré ;
- `storageKey` : chemin relatif interne sur ce volume.

Exemple :

```text
volumeId = local
storageKey = 507f1f77bcf86cd799439011/folder/report.pdf
```

Le client ne doit jamais fournir un chemin disque complet. Le backend :

1. résout d'abord le volume à partir de la configuration ;
2. normalise le chemin relatif demandé ;
3. préfixe le chemin avec l'identifiant utilisateur si nécessaire ;
4. reconstruit le chemin disque final avec `mountPath + storageKey` ;
5. vérifie que le chemin final reste bien sous le point de montage du volume.

Effet de sécurité :

- pas de sortie hors volume ;
- pas d'accès au stockage d'un autre utilisateur ;
- pas de dépendance à un chemin absolu venant du client.

## Lecture redondante

Pour `drive` et `photos`, la lecture d'un fichier peut utiliser un fallback de redondance via `resolveReadableStoragePath`.

Règle :

1. le backend essaie d'abord le volume attendu ;
2. il essaie ensuite les volumes de redondance configurés ;
3. si aucun fichier lisible n'existe, il échoue proprement.

Cela ne change pas la règle de sécurité : seul un `storageKey` interne déjà validé est utilisé.

## Scan disque

Lors du scan photo, les chemins trouvés sur disque sont retransformés en `storageKey` relatif.

Un chemin scanné est ignoré si :

- il devient vide après normalisation ;
- il commence par `..` ;
- il pointe vers un symlink ;
- il n'est pas un fichier image attendu.

## Résumé opérationnel

Si une nouvelle feature manipule des fichiers, elle doit respecter cette règle :

1. ne jamais prendre un chemin disque brut depuis le client ;
2. normaliser en chemin relatif ;
3. résoudre à partir d'une racine contrôlée ;
4. vérifier que la résolution finale reste dans cette racine ;
5. ignorer ou rejeter les symlinks.
