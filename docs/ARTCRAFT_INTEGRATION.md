# Integration ArtCraft dans GG-Project

## Demande du proprietaire

Ajouter les outils de la suite creatrice **ArtCraft** dans l'experience GG-Project (cloud personnel), tout en conservant la methode de developpement guidee par les preuves, l'architecture existante et la confidentialite des donnees.

Etat au 2026-11-08 : **cadrage technique seulement**. Aucun outil ArtCraft n'est encore installe, integre au frontend, autorise a lire les fichiers du cloud ou deploye.

## Sources de reference

- Suite officielle native (16 applications selon le catalogue actuel) : https://getartcraft.com/apps
- Catalogue des applications web hebergees : https://artcrafttools.com/fr/tools/
- Capacites d'automatisation annoncees (CLI/MCP) : https://getartcraft.app/fr/ai

Les noms de domaine et produits proches ne garantissent pas une origine commune. Verifier la provenance, la licence et les sources exactes avant toute installation, automatisation ou transfert. Ne pas melanger les produits homonymes.

## Catalogue initial - a verifier avant integration

| Famille | Outils candidats | Usage possible dans GG |
|---|---|---|
| Images | PhotoCraft, LightCraft | Ouvrir ou retoucher une copie d'une photo |
| Vectoriel et design | VectorCraft, DesignCraft, FigCraft | Creer des SVG et maquettes |
| Documents | WordCraft, PdfCraft | Editer des documents ou reorganiser des PDF |
| Tableurs et presentations | GridCraft, DeckCraft | Travailler sur XLSX et PPTX |
| Video et audio | FilmCraft, EffectCraft, SoundCraft | Montage ou creation de media |
| CAO et 3D | CADCraft, TextureCraft, MaterialCraft | Edition et export de modeles ou textures |
| Exploration | Craft Anything | Outil optionnel de creation logicielle |

Ce tableau est un **inventaire de candidats**, pas une liste de fonctions installees. Certaines applications n'ont pas de version web hebergee ; ne pas les traiter comme integrables en iframe. Le nombre d'outils et les interfaces evoluent.

## Architecture cible et limites

### Etape A - catalogue et lancement (premiere tranche, sans donnees privees)

- Ajouter, sur demande explicite du proprietaire, une entree `Outils creatifs` a la navigation `GG-Front`, avec catalogue configure et lanceurs.
- Lancer les applications officielles compatibles depuis un lien explicite, dans un nouvel onglet par defaut. Ne jamais pretendre qu'elles sont integrees ou self-hosted si elles sont simplement liees.
- Aucun jeton, cookie, contenu de fichier ou chemin interne GG-Project n'est transmis.
- Respecter CSP, accessibilite, navigation clavier et indicateur de sortie vers un site externe.
- Tester le catalogue et les liens, puis faire une demonstration utilisateur. Aucune bibliotheque ni service additionnel si des liens suffisent.

### Etape B - ouvrir/editer un fichier (uniquement si reellement supporte)

- Auditer les formats et modes d'ouverture/export des applications concernees. Privilegier les formats SVG, PDF, PNG, DOCX, XLSX ou PPTX selon le produit.
- Le backend `GG-API` conserve les autorisations, la gestion des chemins et les ACL existants ; aucune cle d'acces GG n'est communiquee a un outil tiers.
- Pour un editeur purement local/browser : selection ou telechargement d'une copie **sur action de l'utilisateur** ; reimport du resultat via l'API GG et validation du type/taille.
- Pour un flux integre : definir d'abord un contrat partage dans `GG-Shared`, controles de consentement, gestion des versions et des conflits, audit des formats et politique de sauvegarde.
- Si l'application est uniquement native, proposer le telechargement + ouverture locale ; ne pas inventer un protocole web.
- Interdire les liens directs non authentifies vers les volumes, les chemins absolus et l'exposition publique des assets prives.

### Etape C - automatisation optionnelle

- CLI/MCP uniquement apres validation des versions, des interfaces et du modele de permissions.
- Executer dans un contexte isole, sans secrets utilisateur accessibles par defaut.
- Toute operation d'ecriture, partage ou transfert de donnees demande une confirmation.
- Aucune activation en production implicite.

## Preuves et decision par tranche

Pour chaque outil candidat, consigner :
`Produit | URL/source | Licence | Version | Mode (web/natif/CLI) | Import/export verifie | Compatibilite | Risques | Decision`.

- `CI PASS` : tests automatises du catalogue, des liens ou de l'adaptateur.
- `INTEGRATION PASS` : navigation et contrat effectifs contre un environnement de test.
- `HARDWARE PASS` : fonctionnement observe sur un poste/appareil autorise.
- `NOT RUN` : ne constitue pas un echec, ni une preuve de bon fonctionnement.

Ne pas creer de chantiers individuels pour 16 produits sans priorite du proprietaire. Commencer par le plus petit ensemble utile et faire evoluer sur observations reelles.

## Plan de mission pour Codex (apres autorisation de developper)

1. Reperer les composants de navigation et tests de `GG-Front`.
2. Auditer 3 produits prioritaires a choisir parmi les familles ci-dessus, sans installation.
3. Proposer une entree de menu et des liens officiels explicites, aucune transmission de donnees.
4. Creer une seule PR dans `GG-Front` si le proprietaire valide cette tranche, avec tests cibles et CI obligatoire.
5. Rapporter ce qui a ete effectivement verifie et ce qui reste NOT RUN.

Aucune estimation de temps n'est imposee ici : le coordinateur la chiffre apres arbitrage du perimetre.
