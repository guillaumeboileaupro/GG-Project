# TODO — Finaliser l’agent CV privé de GG-Project

## Architecture

- [x] utiliser uniquement Angular, NestJS, TypeScript et MongoDB pour l’agent ;
- [x] supprimer le sous-module d’exécution `CV` ;
- [x] supprimer FastAPI, SQLite, les workflows Python et le conteneur agent ;
- [x] conserver le dépôt `CV` uniquement comme référence de portage ;
- [x] intégrer le registre multi-provider dans NestJS ;
- [x] intégrer le parcours analyse, questions, réponses, validation, génération et révision ;
- [x] conserver les pages publiques sans modification visuelle ;
- [x] ne créer aucun nouveau port, réseau, volume ou service Docker.

## Frontend privé

- [x] conserver la route protégée `/admin/cv-agent` ;
- [x] réutiliser les styles, le thème, le responsive et l’i18n existants ;
- [x] afficher les modèles disponibles et leur état de configuration ;
- [x] analyser l’offre avant toute génération ;
- [x] afficher forces, écarts, recommandations et questions utiles ;
- [x] mémoriser les réponses et recalculer le match ;
- [x] demander une confirmation avant génération ;
- [x] permettre une révision ;
- [x] proposer deux téléchargements séparés ;
- [x] conserver les statuts et notes privées ;
- [x] conserver une lecture compatible des anciens enregistrements de suivi.

## Backend NestJS

- [x] protéger toutes les routes avec JWT et contrôle administrateur ;
- [x] filtrer les candidatures par utilisateur ;
- [x] conserver la conversation dans `cv_agent_sessions` ;
- [x] conserver les offres, réponses, brouillons et sources LaTeX dans `cv_applications` ;
- [x] ne pas persister un message après un échec provider ;
- [x] utiliser l’ensemble du profil privé, pas une liste fixe d’expériences ;
- [x] relier les expériences générées à des `sourceId` du profil ;
- [x] invalider les documents après une nouvelle réponse ;
- [x] conserver la proposition publique séparée et soumise à confirmation.

## Providers LLM

- [x] porter le registre Gemini, Groq, OpenRouter, Cerebras, Mistral, GitHub Models et OpenAI ;
- [x] utiliser les variables propres à chaque provider ;
- [x] supprimer les variables génériques `CV_AGENT_API_URL` et `CV_AGENT_API_KEY` ;
- [x] ne transmettre aucune clé au frontend ;
- [x] ne fournir aucun faux fallback local ;
- [x] retourner une erreur contrôlée si le modèle ou la clé manque ;
- [x] gérer JSON Schema, JSON object, erreurs HTTP, réseau et timeout ;
- [ ] configurer localement au moins une vraie clé provider ;
- [ ] configurer les secrets de production hors Git.

## Génération et contrôle factuel

- [x] faire produire au LLM uniquement un objet structuré ;
- [x] interdire au modèle de produire le LaTeX final ;
- [x] exécuter un second passage de contrôle factuel ;
- [x] vérifier les `sourceId` d’expériences et de projets ;
- [x] vérifier les nombres de puces, projets et groupes de compétences ;
- [x] refuser les doublons et les contenus dangereux ;
- [x] conserver le libellé employeur `CNES` pour l’expérience concernée ;
- [x] utiliser tout le corpus du profil disponible dans MongoDB.

## Renderer AltaCV TypeScript

- [x] porter le template en constante TypeScript déterministe ;
- [x] conserver la palette, la typographie, le ratio de colonnes et l’ordre des sections ;
- [x] échapper toutes les valeurs injectées ;
- [x] supprimer les dépendances à une photo ou à un fichier externe ;
- [x] normaliser les liens LinkedIn et GitHub ;
- [x] rendre la lettre dans un template déterministe séparé ;
- [x] refuser un template incomplet ou un ordre de sections modifié.

## Compilation PDF

- [x] intégrer `latexmk` et les paquets AltaCV dans l’image Node ;
- [x] utiliser `execFile` sans shell ;
- [x] désactiver `shell-escape` ;
- [x] limiter taille, durée, sortie et buffer ;
- [x] utiliser puis supprimer un répertoire temporaire ;
- [x] refuser les commandes LaTeX permettant des accès arbitraires ;
- [x] construire l’image Docker Node complète dans la CI finale ;
- [ ] ouvrir un vrai CV PDF et une vraie lettre PDF.

## Configuration Docker

- [x] transmettre uniquement les variables provider au service Node `api` existant ;
- [x] ne créer aucun service `cv-agent` ;
- [x] ne créer aucun port, réseau ou volume supplémentaire ;
- [x] conserver un override Compose minimal commun au local et à la production ;
- [x] valider la fusion Compose locale ;
- [x] valider la fusion Compose production.

## Tests automatisés API

- [x] tests du contrôleur et des protections ;
- [x] tests du registre provider ;
- [x] tests Gemini, OpenAI et APIs compatibles ;
- [x] tests des erreurs et timeouts provider ;
- [x] tests de l’analyse et des questions ;
- [x] tests de génération et du second contrôle factuel ;
- [x] tests anti-invention et validation des sources ;
- [x] tests du renderer AltaCV ;
- [x] tests de compilation LaTeX sécurisée ;
- [x] tests de conversation et persistance MongoDB ;
- [x] tests du parcours analyse, réponses, génération, révision et téléchargement ;
- [x] tests de proposition et application publique ;
- [x] confirmer la dernière exécution verte : 48 suites et 460 tests ;
- [x] confirmer le seuil ciblé de 95 % sur lignes, fonctions, branches et instructions.

Couverture ciblée finale :

- contrôleur : 100 % sur les quatre métriques ;
- provider : 100 % sur les quatre métriques ;
- générateur et contrôle factuel : 100 % sur les quatre métriques ;
- renderer AltaCV : 100 % lignes et fonctions, 95,24 % branches, 98,82 % instructions ;
- compilation LaTeX : 100 % sur les quatre métriques ;
- orchestration MongoDB : 100 % sur les quatre métriques.

## Tests automatisés frontend

- [x] tests du service HTTP ;
- [x] tests du registre de modèles ;
- [x] tests de l’analyse et des questions ;
- [x] tests de confirmation avant génération ;
- [x] tests de révision et téléchargements ;
- [x] tests de mise à jour publique ;
- [x] tests i18n et responsive ;
- [x] confirmer la dernière exécution verte : 496 tests ;
- [x] confirmer le seuil ciblé de 95 % sur les quatre métriques.

Le composant, le service HTTP et le dictionnaire i18n atteignent chacun 100 % sur les quatre métriques ciblées.

## Validation manuelle obligatoire

- [ ] démarrer GG-Project avec une vraie clé non commitée ;
- [ ] vérifier que la liste des modèles reflète les clés présentes ;
- [ ] envoyer une information à l’agent et vérifier sa persistance ;
- [ ] analyser une vraie offre ;
- [ ] répondre à une question utile ;
- [ ] vérifier le recalcul du match ;
- [ ] annuler puis confirmer une génération ;
- [ ] télécharger et ouvrir le CV AltaCV ;
- [ ] vérifier que le CV tient sur deux pages au maximum ;
- [ ] télécharger et ouvrir la lettre ;
- [ ] vérifier l’absence de faits inventés ;
- [ ] demander une révision et ouvrir le nouveau PDF ;
- [ ] préparer puis appliquer une mise à jour du CV public ;
- [ ] vérifier que l’apparence publique reste strictement identique.

## État de fusion

Toutes les validations automatisées sont vertes. La PR reste en brouillon tant que le parcours réel avec une clé provider non commitée, l’ouverture des PDF et la vérification visuelle des pages publiques ne sont pas terminés.
