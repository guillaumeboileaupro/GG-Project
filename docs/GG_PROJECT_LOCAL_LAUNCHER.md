# GG-Project Local

`GG-Project Local` est une interface graphique Ubuntu lancée uniquement à la
demande. Elle ne crée ni serveur permanent, ni démon, ni démarrage automatique.

## Architecture

- `scripts/desktop/local-launcher/gg_project_local.c` contient la fenêtre
  GTK 3 native et intègre l'interface avec WebKitGTK.
- Les fichiers HTML/CSS/JS de `scripts/desktop/local-launcher/` sont ceux de
  l'interface validée initialement dans Chromium.
- `scripts/desktop/install_linux_launcher.sh` compile le binaire utilisateur
  avec GTK 3 puis installe l'entrée Ubuntu.
- Les opérations restent déléguées aux cibles existantes du `Makefile`.
  Aucune commande saisie par l'utilisateur n'est exécutée.

L'interface est une fenêtre GTK native avec les décorations GNOME, comme le
Terminal. WebKitGTK affiche l'interface HTML/CSS à l'identique sans lancer
Chromium. Un serveur Node écoute uniquement sur `127.0.0.1`, sur un port
aléatoire, pendant la vie de la fenêtre puis s'arrête avec elle.

## Installation et désinstallation

```bash
make install-local-launcher
make uninstall-local-launcher
```

L'installation utilisateur, sans `sudo`, crée uniquement :

- `~/.local/share/applications/gg-project-local.desktop`
- `~/.local/share/icons/gg-project-local.svg` (monogramme officiel sans fond,
  avec la mention `LOCAL`)
- `~/.local/lib/gg-project-local/gg-project-local`

La source unique de cette icône est
`scripts/desktop/local-launcher/logo-local.svg`.
Elle est réservée à Ubuntu, au dock et à l'icône de fenêtre.

Rechercher ensuite **GG-Project Local** dans le menu des applications Ubuntu.
L'application peut être ajoutée aux favoris du dock. Le fichier `.desktop`
utilise le chemin absolu du dépôt et ne dépend pas du répertoire courant.

L'installation ajoute aussi **GG-Project Prod** avec `logo-prod.svg`. Cette
seconde entrée utilise exclusivement `.env.prod`, les fichiers Compose de
production et les cibles `make up-prod`, `make down-prod`,
`make print-api-env-prod` et `make logs-prod`. Les démarrages et arrêts
production demandent une confirmation explicite.

La désinstallation retire uniquement ces deux fichiers. Elle ne touche ni aux
conteneurs, ni aux volumes, ni aux données.

## Fonctionnement

Les actions démarrer, démarrer avec le frontend, arrêter et diagnostiquer
appellent les cibles `make` existantes. L'ouverture utilise `xdg-open` sur
l'adresse du frontend détectée. Les audits et l'environnement API sont
disponibles dans l'onglet Outils. Les valeurs dont le nom évoque un secret,
mot de passe, jeton ou clé sont masquées avant affichage.

Les services sont découverts avec `docker compose config --services`; leur état,
leur santé et leurs ports publiés proviennent de `docker compose ps --format
json`. Les URL sont donc construites depuis les ports réellement publiés.
MongoDB, Redis et le proxy Docker restent visibles et copiables, mais ne sont
jamais ouverts dans un navigateur.

Les logs utilisent `docker compose logs`. Le suivi actualise les dernières
lignes à intervalle régulier et s'arrête dès que la fenêtre est fermée.

## Diagnostic et limites connues

Le bouton **Diagnostic** exécute `make doctor`. Toute sortie d'erreur et tout
code d'échec sont conservés dans l'interface. Docker doit être installé, actif
et utilisable par l'utilisateur sans `sudo`.

GTK 3, WebKitGTK 4.0 et leurs fichiers de développement doivent être
disponibles. La fenêtre s'ouvre à `1100 × 780` pixels avec un cadre GNOME natif.

Le contrôle après fermeture de session ou redémarrage et l'intégration réelle
au menu GNOME nécessitent une session graphique Ubuntu et restent des
vérifications manuelles.
