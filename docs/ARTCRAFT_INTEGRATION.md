# Plan technique ArtCraft

État vérifié le 2026-11-08. Cadrage uniquement : aucun outil installé, aucun fichier GG transmis et aucun développement ArtCraft commencé.

## Sources et limites de preuve

Sources primaires : [catalogue officiel](https://getartcraft.com/apps), pages produit et dépôts GitHub `storytold/*`. Le catalogue annonce 16 outils Rust, locaux et open source; 15 annoncent une cible WebAssembly, FilmCraft restant natif. Ces annonces ne prouvent pas à elles seules la maturité, la compatibilité iframe, une API stable ou la fidélité de chaque format.

ArtCraft Studio (`app.getartcraft.com`) est un service génératif distinct : son usage peut transférer des données vers un tiers. Il est hors première tranche et interdit pour des fichiers privés sans autorisation explicite, examen contractuel et politique de rétention.

## Inventaire utile

| Famille | Outils | État technique annoncé | Classe d'intégration possible |
|---|---|---|---|
| Images | PhotoCraft, LightCraft | PhotoCraft early alpha, natif + WASM, PSD/PSB et formats raster; LightCraft en développement | natif ou Web auto-hébergé à qualifier |
| Vectoriel/design | VectorCraft, DesignCraft, FigCraft | natif + WASM annoncés, maturité variable | idem; aucun contrat GG vérifié |
| PDF | PdfCraft | v0.2.1 annoncé, natif + archive Web auto-hébergeable, opérations PDF | candidat pilote lecture/édition de copie |
| Documents | WordCraft | v0.16.0 annoncé; DOCX, ODT/RTF/HTML/MD/TXT, export PDF; natif + Web | candidat pilote import/export |
| Tableurs | GridCraft | v0.5.0 annoncé; XLSX; natif + Web | phase ultérieure |
| Présentations | DeckCraft | v0.5.0 annoncé; PPTX, PDF/images; natif + Web | phase ultérieure |
| Audio/vidéo | SoundCraft, FilmCraft, EffectCraft | Sound/Effect : Web annoncé; FilmCraft : natif seulement; tous en développement | téléchargement/ouverture locale d'abord |
| 3D/CAO | TextureCraft, MaterialCraft, CADCraft | natif + Web annoncés, en développement | hors pilote |
| Création logicielle | Craft Anything | early alpha, natif + Web annoncé | hors pilote |

Exemple de licence vérifié : PhotoCraft est `MIT OR Apache-2.0`; ses marques et certains assets ont des conditions séparées. La licence doit être vérifiée dépôt par dépôt et version par version avant distribution. « Open source » au niveau du catalogue ne suffit pas pour conclure sur tous les binaires et assets.

## Quatre modes à ne pas confondre

1. **Lien externe** : nouvel onglet, aucun fichier ni secret transmis. Simple et réversible, mais aucune édition GG intégrée.
2. **WebAssembly auto-hébergé** : fichiers statiques servis sous origine contrôlée. Possible seulement si l'archive, sa licence, CSP, dépendances réseau, mises à jour et API de fichier sont vérifiées. Une iframe n'est pas présumée.
3. **Application native** : téléchargement explicite puis ouverture locale par l'utilisateur. Le navigateur ne peut pas promettre un lancement portable ni une sauvegarde automatique.
4. **Intégration fichiers GG** : export d'une version autorisée, édition, puis réimport contrôlé. Elle exige un contrat, consentement, contrôle de version/conflit, validation MIME/taille et audit. Aucun CLI/MCP ne reçoit directement les volumes GG.

## Architecture proposée

Le contrôle reste dans `GG-API` :

`GG-Front (choix explicite) → GG-API (JWT + ACL + version) → copie de travail bornée → outil local/Web isolé → réimport GG-API → nouvelle version`

- `GG-Front` affiche le mode réel et demande confirmation avant export/import.
- `GG-API` vérifie propriétaire/ACL, chemin relatif, taille, MIME, quota et version attendue. Il émet au besoin un objet éphémère à usage unique, jamais un chemin de volume.
- `GG-Shared` ne reçoit un contrat `EditorSession` que lorsqu'un pilote démontre le besoin.
- `GG-Infra` sert éventuellement un build WASM épinglé avec CSP restrictive, réseau sortant désactivé par défaut, stockage temporaire isolé et aucune montée des volumes privés.
- La sauvegarde crée une nouvelle version; un conflit de version bloque l'écrasement silencieux.
- Journaux sans contenu de fichier, secret ni chemin privé. Nettoyage borné des copies temporaires.

## Ordre de réalisation soumis à validation

1. **Décision propriétaire** : choisir un besoin réel et un seul format pilote. Recommandation : PdfCraft ou WordCraft, car leurs formats et builds Web sont publiquement décrits.
2. **Spike local sans donnée privée** : vérifier licence exacte, SHA/version, archive Web, appels réseau, CSP, ouverture/export d'un fichier synthétique et comportement hors ligne. Aucun code GG si le test échoue.
3. **Catalogue minimal** : si utile, liens officiels explicites en nouvel onglet, zéro transfert. Ce n'est pas une intégration fichiers.
4. **Pilote auto-hébergé** : seulement après spike concluant; copie synthétique, origine isolée et import manuel via API existante.
5. **Contrat versionné** : seulement si le pilote nécessite réellement ouvrir/sauvegarder depuis GG.
6. **Extension outil par outil** : décision distincte selon licence, formats, maturité, sécurité et bénéfice observé.

## Critères de passage

Pour chaque candidat consigner : `produit | dépôt/version/SHA | licence code/assets/marque | natif/Web/CLI/MCP | formats testés | réseau observé | auto-hébergement | API fichier | CSP | décision`.

Aucune affirmation d'intégration avant un test sur fichier synthétique et la CI du SHA GG concerné. `CI PASS` ne vaut ni `INTEGRATION PASS` ni validation avec données réelles. Aucun déploiement dans cette mission.
