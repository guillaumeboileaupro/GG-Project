# Agent CV - import local et PDF

## Objectif

GG-Project doit rester autonome. L'agent CV ne synchronise pas un dépôt GitHub par défaut.
La connaissance privée est importée depuis une archive ZIP locale, puis stockée dans MongoDB pour l'utilisateur propriétaire configuré.

## Préconditions

- `CV_AGENT_PRIVATE_OWNER_EMAIL` doit correspondre a l'utilisateur admin propriétaire.
- `CV_AGENT_SOURCE_REPOSITORY` doit rester vide sauf test explicite d'une source distante.
- `CV_AGENT_SYNC_SOURCE_ON_START=false` doit rester la valeur par défaut.
- L'archive de référence actuelle est `Resume_guillaume_boileau_phd.zip`.

## Import local

Dans `/admin/cv-agent` :

1. Choisir l'archive ZIP locale.
2. Lancer un dry-run.
3. Vérifier les compteurs :
   - fichiers importables ;
   - faits ;
   - compétences ;
   - CV historiques ;
   - fichiers ignores.
4. Désactiver le dry-run.
5. Lancer l'import réel.

L'endpoint utilisé est `POST /cv-agent/sources/import-zip` avec multipart `file` et `dryRun`.

## Données importées

L'import garde uniquement les contenus utiles :

- `private_profile_seed_guillaume.json` ;
- `guillaume_profile_connaissance_complete_v4*.json` ;
- `guillaume_decision_profile*.json` ;
- `profile/*.yaml` comme sources auditées ;
- `applications/**/CV*.tex` comme corpus historique ;
- `job_agent/` et `scripts/` comme références de logique ;
- fichiers LaTeX support : `.cls`, `.tex`, `.bib`, `.bst`.

L'import refuse :

- chemins absolus ou `..` ;
- `.git`, `.venv`, `node_modules`, caches ;
- `.env` ;
- PDF, images, archives, bases SQLite, fichiers binaires.

## Rebuild de la connaissance Mongo

L'import réel remplace le snapshot `cv_agent_sources` de l'utilisateur par les fichiers importables de l'archive.
Il reconstruit aussi `cv_agent_knowledge` avec :

- faits appris depuis `private_profile_seed_guillaume.json` ;
- profil complet importé ;
- compétences et règles de décision ;
- règles de matching et séparation des connaissances ;
- références de CV historiques.

Pour repartir de zéro, supprimer les documents Mongo de l'utilisateur dans :

- `cv_agent_sources` ;
- `cv_agent_knowledge` ;
- `cv_agent_sessions` si la conversation active doit aussi être effacée ;
- `cv_applications` si les candidatures générées doivent être supprimées.

Puis refaire un import ZIP local.

## Chaîne LaTeX/PDF

Le LLM ne produit pas le LaTeX final. Il produit un brouillon structuré.
Le backend TypeScript rend ensuite :

- `cv.tex` ;
- `letter.tex`.

La compilation utilise `latexmk` dans un dossier temporaire isolé avec `-no-shell-escape`.
Le moteur attendu est celui appelé par `latexmk`; l'environnement doit donc fournir une distribution LaTeX complète compatible avec AltaCV.
Les fichiers LaTeX support importés depuis MongoDB sont écrits dans ce dossier temporaire avant compilation.
Le PDF est accepté seulement si :

- la compilation réussit ;
- le fichier n'est pas vide ;
- la taille reste sous la limite ;
- le contenu commence par `%PDF`.

Les champs Mongo `cvCompileStatus` et `letterCompileStatus` stockent l'état réel de compilation.
Les statuts finaux `reviewed` et `sent` sont refusés tant que les documents requis ne sont pas compilés.

En CI, les tests peuvent mocker le compilateur lorsque LaTeX n'est pas installé. Le contrat à préserver reste le même :
commande isolée, fichiers support écrits dans le dossier temporaire, refus d'un artefact absent ou non PDF.
