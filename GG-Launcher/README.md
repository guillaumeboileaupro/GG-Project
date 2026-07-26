# GG-Project Local Launcher

Lanceur graphique Linux pour démarrer GG-Project sans afficher de terminal.

## Installation

Depuis la racine du dépôt :

```bash
make install-local-launcher
```

L'installation :

- installe les dépendances Electron uniquement dans `GG-Launcher/node_modules` ;
- compile le code TypeScript dans `GG-Launcher/dist` ;
- installe l'icône utilisateur dans `~/.local/share/icons/hicolor/scalable/apps` ;
- installe `gg-project-local.desktop` dans `~/.local/share/applications` ;
- configure `Terminal=false`.

Aucun service permanent en arrière-plan n'est ajouté.

## Utilisation

Rechercher **GG-Project Local** dans le menu des applications.

La fenêtre affiche l'état du démarrage, les erreurs et un journal repliable. Après validation de la stack locale, la même fenêtre charge l'interface GG-Project.

Les services démarrés par le lanceur sont arrêtés proprement lors de la fermeture de la fenêtre. Une stack déjà active avant l'ouverture du lanceur n'est pas arrêtée.
