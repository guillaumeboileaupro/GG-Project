# GG-Project Local

`GG-Project Local` est une interface graphique Ubuntu lancée uniquement à la
demande. Elle ne crée ni serveur permanent, ni démon, ni démarrage automatique.

## Architecture

- `scripts/desktop/gg-project-local` lance l'application avec Node.js.
- `scripts/desktop/local-launcher/server.mjs` fournit l'API locale éphémère et ouvre le
  control center dans une fenêtre navigateur dédiée.
- `scripts/desktop/local-launcher/` contient l'interface, la détection Docker,
  les actions autorisées et le masquage des secrets.
- Les opérations restent déléguées aux cibles existantes du `Makefile`.
  Aucune commande saisie par l'utilisateur n'est exécutée.

L'interface utilise HTML/CSS natif pour reprendre fidèlement les tokens visuels
du frontend. Le serveur HTTP écoute uniquement sur `127.0.0.1`, sur un port
aléatoire, et s'arrête avec la fenêtre. Il ne nécessite ni Electron, ni
dépendance supplémentaire, ni Python, ni démon.

## Installation et désinstallation

```bash
make install-local-launcher
make uninstall-local-launcher
```

L'installation utilisateur, sans `sudo`, crée uniquement :

- `~/.local/share/applications/gg-project-local.desktop`
- `~/.local/share/icons/gg-project-local.svg` (monogramme officiel sans fond,
  avec la mention `LOCAL`)

La source unique de cette icône est
`scripts/desktop/local-launcher/logo-local.svg`.
Elle est réservée à Ubuntu, au dock et à l'icône de fenêtre. L'en-tête de
l'interface utilise le logo habituel
`GG-Front/src/assets/logo-gg-project.svg`.

Rechercher ensuite **GG-Project Local** dans le menu des applications Ubuntu.
L'application peut être ajoutée aux favoris du dock. Le fichier `.desktop`
utilise le chemin absolu du dépôt et ne dépend pas du répertoire courant.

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

Chromium, Chromium Browser ou Google Chrome doit être disponible pour le mode
fenêtre sans barre de navigation et le regroupement sous l'icône du lanceur.
La fenêtre s'ouvre à `1100 × 780` pixels et l'interface reste responsive sur
les écrans plus petits.

Le contrôle après fermeture de session ou redémarrage et l'intégration réelle
au menu GNOME nécessitent une session graphique Ubuntu et restent des
vérifications manuelles.
