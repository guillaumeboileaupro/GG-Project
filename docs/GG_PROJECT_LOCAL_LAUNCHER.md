# GG-Project Local

`GG-Project Local` est une interface graphique Ubuntu lancée uniquement à la
demande. Elle ne crée ni serveur permanent, ni démon, ni démarrage automatique.

## Architecture

- `scripts/desktop/gg-project-local` lance l'application avec le Python système
  `/usr/bin/python3`, sans dépendre d'un environnement virtuel ou Conda actif.
- `gg_project_local/app.py` contient l'interface Tkinter.
- `gg_project_local/core.py` isole la détection Docker, les processus, les URL
  et le masquage des secrets afin de les tester sans interface graphique.
- Les opérations restent déléguées aux cibles existantes du `Makefile`.
  Aucune commande saisie par l'utilisateur n'est exécutée.

Tkinter a été retenu car il est léger, inclus dans l'installation Python
standard d'Ubuntu Desktop 22.04 et ne nécessite ni Electron, ni serveur web, ni
nouvelle dépendance du projet.

## Installation et désinstallation

```bash
make install-local-launcher
make uninstall-local-launcher
```

L'installation utilisateur, sans `sudo`, crée uniquement :

- `~/.local/share/applications/gg-project-local.desktop`
- `~/.local/share/icons/gg-project-local.png` (symbole officiel 512 × 512,
  sans fond)

Rechercher ensuite **GG-Project Local** dans le menu des applications Ubuntu.
L'application peut être ajoutée aux favoris du dock. Le fichier `.desktop`
utilise le chemin absolu du dépôt et ne dépend pas du répertoire courant.

La désinstallation retire uniquement ces deux fichiers. Elle ne touche ni aux
conteneurs, ni aux volumes, ni aux données.

## Fonctionnement

Les actions démarrer, démarrer avec le frontend, ouvrir, arrêter et diagnostiquer
appellent les cibles `make` existantes. Les audits et l'environnement API sont
disponibles dans l'onglet Outils. Les valeurs dont le nom évoque un secret, mot
de passe, jeton ou clé sont masquées avant affichage.

Les services sont découverts avec `docker compose config --services`; leur état,
leur santé et leurs ports publiés proviennent de `docker compose ps --format
json`. Les URL sont donc construites depuis les ports réellement publiés.
MongoDB, Redis et le proxy Docker restent visibles et copiables, mais ne sont
jamais ouverts dans un navigateur.

Les logs utilisent `docker compose logs`. Le suivi s'exécute dans un groupe de
processus distinct, arrêté avec ses enfants lors d'un clic sur « Arrêter le
suivi » ou à la fermeture de la fenêtre.

## Diagnostic et limites connues

Le bouton **Diagnostic** exécute `make doctor`. Toute sortie d'erreur et tout
code d'échec sont conservés dans l'interface. Docker doit être installé, actif
et utilisable par l'utilisateur sans `sudo`.

Tkinter (`python3-tk`) doit être disponible. Il est normalement présent sur
Ubuntu Desktop 22.04, mais une installation minimale peut ne pas l'inclure. Le
lanceur n'installe jamais ce paquet automatiquement.

Le contrôle après fermeture de session ou redémarrage et l'intégration réelle
au menu GNOME nécessitent une session graphique Ubuntu et restent des
vérifications manuelles.
