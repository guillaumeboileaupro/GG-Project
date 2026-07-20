# TODO - Agent CV : import local ZIP vers MongoDB

## Objectif

Remplacer la logique de synchronisation implicite d'un repo CV externe par un import local, explicite et contrôlé depuis une archive ZIP fournie par Guillaume.

Source analysée :

```text
/home/gboileau/Documents/CV/Resume_guillaume_boileau_phd.zip
```

Restitution de contexte à conserver comme référence :

```text
/home/gboileau/.codex/attachments/365072ba-3303-446d-91d2-0395c693594a/pasted-text.txt
```

L'agent doit charger sa connaissance depuis MongoDB. Il ne doit pas dépendre automatiquement d'un repo GitHub externe.

Tous les mécanismes utiles de l'ancien agent doivent être adaptés dans GG-Project. L'ancien projet Python sert de référence fonctionnelle, mais GG-Project doit porter la logique dans son architecture actuelle NestJS/Angular/MongoDB.

La génération finale doit produire de vrais fichiers `.tex` et PDF à partir du template LaTeX de Guillaume, notamment le style AltaCV existant. Le LLM ne doit pas écrire librement le LaTeX complet : il doit produire du contenu structuré, puis GG-Project rend ce contenu dans le template verrouillé et compile avec LaTeX.

## Constat

Le ZIP contient le repo agent CV historique complet :

- `job_agent/` : logique Python de l'ancien agent ;
- `profile/` : profil YAML, compétences, expériences, critères, variantes ;
- `private_profile_seed_guillaume.json` : seed privé de 56 faits ;
- `guillaume_profile_connaissance_complete_v4.json` : profil de connaissance complet, 82 compétences ;
- `guillaume_decision_profile_complete.json` et variantes de décision ;
- `data/profile.db` : ancienne mémoire SQLite ;
- `applications/**/CV*.tex` : corpus historique de CV ciblés.

Le document de restitution confirme que la tâche n'est pas une synchronisation continue du dépôt `CV`, mais une migration initiale unique vers MongoDB, puis un fonctionnement autonome dans GG-Project.

Le ZIP contient aussi beaucoup d'éléments à exclure :

- `.venv/`
- `.git/`
- `__pycache__/`
- `.pytest_cache/`
- PDF générés
- images
- fichiers LaTeX compilés (`.aux`, `.log`, `.out`, `.fls`, `.fdb_latexmk`, etc.)
- binaires.

## Règles

- Ne pas importer le ZIP brut dans Git.
- Ne pas commiter de base privée ou de dump Mongo.
- Ne pas synchroniser automatiquement `guillaumeboileaupro/CV`.
- Ne pas utiliser de source distante implicite.
- Ne pas importer les PDF/images/binaires.
- Ne pas inventer de faits pendant l'import.
- Conserver la provenance : chemin ZIP, type de source, checksum, date d'import.
- L'import doit être idempotent.
- L'import doit être limité au propriétaire privé configuré.
- Tous les mécanismes agent existants doivent être portés/adaptés dans GG-Project lorsqu'ils sont utiles au workflow.
- La génération PDF doit utiliser les templates LaTeX/AltaCV de Guillaume.
- Le LLM ne doit jamais produire directement le document LaTeX final complet sans passage par le renderer contrôlé.
- Les `.tex` générés doivent rester téléchargeables en plus des PDF.
- La compilation LaTeX doit être reproductible, isolée et vérifiée.

## Phase 1 - Neutraliser la synchro externe implicite

- [x] Supprimer le fallback dur vers `guillaumeboileaupro/CV` dans l'API.
- [x] Mettre `CV_AGENT_SYNC_SOURCE_ON_START=false` par défaut.
- [x] Laisser `CV_AGENT_SOURCE_REPOSITORY` vide par défaut.
- [x] Vérifier que l'agent fonctionne sans repo externe.
- [x] Ajouter un test : aucune synchro distante n'est lancée si la source n'est pas explicitement configurée.
- [x] Supprimer la route `/cv-agent/sources/sync`.
- [x] Supprimer ou remplacer le bouton UI `Resynchroniser le dépôt CV`.
- [x] Remplacer le vocabulaire `sync` par `import archive locale` / `migration initiale`.
- [x] Vérifier que le bootstrap ne lance aucune importation distante au démarrage.

## Phase 2 - Créer le modèle Mongo d'import local

- [x] Définir une collection `cv_agent_sources` ou adapter l'existante.
- [x] Champs minimum :
  - `userId`
  - `sourceType`: `zip_archive`, `seed_json`, `decision_profile`, `yaml_profile`, `historical_cv`, `legacy_sqlite`, `agent_logic_reference`
  - `archiveName`
  - `path`
  - `kind`
  - `content`
  - `checksum`
  - `metadata`
  - `importedAt`
- [x] Ajouter index unique `userId + path + checksum` ou équivalent.
- [x] Prévoir suppression/remplacement propre d'un snapshot d'import.

## Phase 3 - Importer le ZIP local contrôlé

- [x] Créer un service backend `CvAgentArchiveImportService`.
- [x] Lire l'archive ZIP localement ou via upload admin.
- [x] Refuser les entrées dangereuses :
  - chemins absolus ;
  - `..` ;
  - fichiers trop gros ;
  - extensions binaires ;
  - `.venv`, `.git`, caches.
- [x] Extraire/importer seulement :
  - `private_profile_seed_guillaume.json`
  - `guillaume_profile_connaissance_complete_v4.json`
  - `guillaume_decision_profile*.json`
  - `profile/*.yaml`
  - `applications/**/CV*.tex`
  - fichiers Python utiles de `job_agent/` comme référence de logique, pas comme runtime.
- [x] Stocker les contenus utiles en MongoDB.
- [x] Retourner un résumé :
  - [x] nombre de faits ;
  - [x] nombre de compétences ;
  - [x] nombre de CV historiques ;
  - [x] nombre de fichiers ignorés ;
  - [x] erreurs éventuelles.

## Phase 4 - Importer la mémoire structurée

- [x] Parser `private_profile_seed_guillaume.json`.
- [x] Convertir les 56 faits en documents Mongo `cv_agent_knowledge`.
- [x] Conserver :
  - `category`
  - `fact_key`
  - `value`
  - `status`
  - `confidence`
  - `source_type`
  - `source_ref`
  - `source_date`
  - `tags`
- [x] Parser `guillaume_profile_connaissance_complete_v4.json`.
- [x] Importer les 82 compétences comme connaissance de décision.
- [x] Importer les règles :
  - `decision_semantics`
  - `career_preferences`
  - `hard_rules`
  - `match_engine_policy`
  - `knowledge_policy`
  - `knowledge_separation`
- [x] Conserver l'ancien objet complet dans `legacyProfileDb` ou équivalent lorsque pertinent.
- [x] Importer les 100 messages les plus récents de l'ancienne conversation comme contexte actif si présents.
- [x] Parser `profile/*.yaml` et mapper vers les collections existantes ou une collection source.

## Phase 5 - Importer l'ancien SQLite

- [x] Lire `data/profile.db` depuis le ZIP sans l'écrire durablement dans le repo.
- [x] Documenter la règle SQLite : toutes les bases SQLite sont refusées, sauf `data/profile.db`, traitée séparément comme mémoire historique à migrer.
- [x] Importer tables utiles :
  - `facts` [x]
  - `fact_tags` [x]
  - `offers` [x]
  - `questions` [x]
  - `matches` [x]
  - `chat_messages` [x]
- [x] Mapper vers MongoDB :
  - faits privés ; [x]
  - historique de questions ; [x]
  - historique de matching ; [x]
  - conversation mémoire. [x]
- [x] Gérer les doublons avec checksum/source unique.
- [x] Ajouter un test d'import sur fixture SQLite minimale.

## Phase 6 - Corpus CV historique

- [x] Importer `applications/**/CV*.tex` seulement.
- [x] Exclure PDF et fichiers compilés.
- [x] Reprendre la logique de `job_agent/cv_corpus.py` :
  - extraction de fragments ; [x]
  - déduplication ; [x]
  - tokenisation ; [x]
  - ranking par proximité avec une offre ; [x]
  - sélection de 3 à 6 références. [x]
- [x] Adapter en TypeScript/NestJS.
- [x] Stocker les CV historiques en MongoDB avec :
  - chemin ; [x]
  - contenu `.tex` ; [x]
  - tagline si trouvée ; [x]
  - fragments dédupliqués ; [x]
  - checksum. [x]

## Phase 7 - Adapter tous les mécanismes agent dans GG-Project

- [x] Étudier et porter/adaptater la logique de :
  - `job_agent/profile_store.py` : faits, statuts, confiance, tags ; [x]
  - `job_agent/decision_profile.py` : décision `yes/partial/no_evidence/unknown/contradictory/rejected` ; [x]
  - `job_agent/matcher.py` : scores profil, critères, géographie ; [x]
  - `job_agent/cv_corpus.py` : corpus historique et ranking ; [x]
  - `job_agent/editorial_guard.py` : contrôle densité/qualité ; [x]
  - `job_agent/cv_template_parser.py` : parsing des CV références ; [x]
  - `job_agent/llm_agent.py` : orchestration LLM et règles de prompt. [x]
- [x] Ne pas exécuter Python en production.
- [x] Ne pas copier aveuglément : traduire les mécanismes dans l'architecture NestJS actuelle.
- [x] Maintenir une équivalence fonctionnelle avec l'ancien agent sur :
  - mémoire privée ; [x]
  - entretien ciblé ; [x]
  - matching explicable ; [x]
  - sélection de références historiques ; [x]
  - synthèse multi-CV ; [x]
  - contrôle factuel ; [x]
  - contrôle éditorial ; [x]
  - génération CV/lettre ; [x]
  - révision interactive ; [x]
  - validation humaine avant génération finale. [x]

## Phase 8 - Renderer LaTeX et génération PDF

- [x] Importer les templates LaTeX utiles depuis le ZIP :
  - `templates/cv/altacv.tex` [x]
  - templates lettre utiles ; [x]
  - `altacv.cls` [x]
  - `sample.bib`, `pubs-authoryear.tex`, `pubs-num.tex` si nécessaires ; [x]
  - assets nécessaires au template, mais pas les PDF générés. [x]
- [x] Stocker les templates dans GG-Project de manière contrôlée, ou en MongoDB si besoin de versionner côté données.
- [x] Créer/adapter un renderer TypeScript qui prend un brouillon structuré et produit :
  - `cv.tex`
  - `letter.tex`
- [ ] Le renderer doit préserver :
  - structure AltaCV ; [x]
  - style visuel ; [x]
  - ordre reverse chronologique ; [x]
  - règles CNES 2023-2025 ; [x]
  - densité des expériences ; [x]
  - sections et blocs issus du template source exact. [ ]
  - validation visuelle du PDF généré face aux CV AltaCV historiques. [ ]
- [x] Compiler les `.tex` avec un moteur LaTeX disponible dans l'environnement.
- [x] Isoler la compilation dans un dossier temporaire.
- [x] Interdire les commandes LaTeX dangereuses.
- [x] Nettoyer les fichiers temporaires après compilation.
- [x] Vérifier que le PDF produit commence par `%PDF`.
- [x] Exposer les téléchargements :
  - CV PDF ;
  - lettre PDF ;
  - CV `.tex` ;
  - lettre `.tex`.
- [x] Ajouter aperçu PDF dans `/admin/cv-agent`.
- [x] Ajouter tests du renderer sur fixture minimale.
- [x] Ajouter test de compilation ou mock propre si LaTeX n'est pas disponible en CI.
- [x] Remplacer la lettre `article` générique par une lettre verrouillée dans l'identité visuelle AltaCV.
- [ ] Aligner le renderer CV sur le template source réel :
  - photo si requise ; [x]
  - liens personnels ; [x]
  - vraies formations professionnelles ; [x]
  - niveaux de langue factuels ; [x]
  - [x] ressources partagées nécessaires à la compilation LaTeX (`altacv.cls`, `.tex`, `.bib`, `.bst`).
  - éviter la reconstruction canonique des sections quand le template source fournit déjà des blocs utilisables. [ ]
- [x] Corriger `Professional Training` : ne pas le remplir avec `profile.interests`.
- [x] Corriger les langues : ne pas attribuer les niveaux par position dans la liste.
- [x] Compiler CV et lettre dès la génération.
- [x] Ne mettre `cvDownloadReady` / `letterDownloadReady` à `true` qu'après compilation réussie.
- [x] Ne permettre la validation finale qu'après compilation réussie.
- [x] Stocker en MongoDB le statut réel de compilation, pas seulement la présence du TeX.

## Phase 9 - UI admin

- [x] Ajouter dans `/admin/cv-agent` un panneau `Import archive locale`.
- [x] Afficher :
  - état de la connaissance Mongo ; [x]
  - dernier import ; [x]
  - nombre de faits ; [x]
  - nombre de compétences ; [x]
  - nombre de CV historiques ; [x]
  - erreurs/entrées ignorées. [x]
- [x] Ajouter bouton `Importer ZIP`.
- [x] Ajouter mode `dry-run`.
- [x] Ajouter confirmation avant remplacement d'un snapshot.
- [x] Ne pas afficher de données privées longues par défaut.
- [x] Ajouter dans le workflow candidature :
  - preview du CV généré ; [x]
  - preview PDF de la lettre, pas seulement le corps texte ; [x]
  - ouvrir automatiquement l'aperçu lettre après génération/révision quand une lettre est incluse ; [x]
  - téléchargement PDF ; [x]
  - téléchargement TeX ; [x]
  - bouton régénérer après consigne ; [x]
  - validation explicite avant génération finale. [x]
- [x] Afficher les CV historiques sélectionnés pour l'offre.
- [x] Afficher clairement les preuves et décisions du matching déterministe.

## Phase 10 - Tests

- [x] Tests unitaires API :
  - filtrage ZIP ; [x]
  - parsing JSON seed ; [x]
  - parsing profil connaissance ; [x]
  - parsing YAML ; [x]
  - import SQLite ; [x]
  - import CV `.tex` ; [x]
  - idempotence ; [x]
  - refus chemins dangereux. [x]
- [x] Tests front :
  - bouton import ; [x]
  - état import ; [x]
  - erreurs ; [x]
  - dry-run. [x]
- [x] Typecheck front/API.
- [x] Test de non-régression : l'agent ne contacte pas GitHub sans configuration explicite.
- [x] Tests de génération :
  - contenu structuré vers `.tex` ; [x]
  - nommage fichiers ; [x]
  - téléchargement TeX ; [x]
  - téléchargement PDF ; [x]
  - refus d'un brouillon trop pauvre ; [x]
  - refus d'un CV sans assez de références historiques. [x]

## Phase 11 - Nettoyage de sécurité

- [x] Vérifier et supprimer le fichier accidentel `personal-cloud-api/noop` s'il existe.
- [x] Vérifier qu'aucun secret `.env` du ZIP n'est importé.
- [x] Vérifier qu'aucun PDF/image du ZIP n'est importé.
- [x] Vérifier qu'aucune donnée privée n'est ajoutée en dur dans le code.
- [x] Documenter la procédure d'import local.
- [x] Documenter la procédure de suppression/rebuild de la connaissance Mongo.
- [x] Documenter la chaîne LaTeX/PDF :
  - dépendances système ; [x]
  - moteur utilisé ; [x]
  - limites de sécurité ; [x]
  - emplacement temporaire ; [x]
  - stratégie CI. [x]
