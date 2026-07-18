# TODO — Finaliser l’agent CV privé de GG-Project

## Architecture

- [x] utiliser GG-Project pour l’interface privée, l’authentification et le suivi ;
- [x] utiliser le dépôt `CV` comme unique moteur de candidature ;
- [x] ajouter le dépôt `CV` comme sous-module épinglé ;
- [x] supprimer le générateur LLM direct ajouté à tort dans NestJS ;
- [x] supprimer le compilateur LaTeX ajouté à tort dans NestJS ;
- [x] conserver la mémoire, le matching, le contrôle factuel et le renderer dans le dépôt `CV` ;
- [x] conserver le service agent optionnel pour le cœur de GG-Project ;
- [x] ne pas exposer le service Python sur un port de l’hôte.

## Frontend privé

- [x] conserver la route `/admin/cv-agent` ;
- [x] réutiliser les styles, le thème, le responsive et l’i18n existants ;
- [x] afficher les modèles du registre réel du dépôt `CV` ;
- [x] indiquer si le modèle choisi est configuré ;
- [x] analyser l’offre avant toute génération ;
- [x] afficher le match, les forces, les écarts et les bloqueurs ;
- [x] afficher les questions réellement utiles ;
- [x] envoyer les réponses à la mémoire du dépôt `CV` ;
- [x] recalculer le match après les réponses ;
- [x] demander une confirmation avant génération ;
- [x] proposer la révision d’une candidature générée ;
- [x] proposer deux téléchargements séparés : CV et lettre ;
- [x] conserver les statuts et notes privées.

## Moteur du dépôt CV

- [x] ajouter une API FastAPI interne sans documentation publique ;
- [x] protéger les routes privées par un jeton interne ;
- [x] conserver le registre multi-provider existant ;
- [x] conserver la mémoire SQLite ;
- [x] persister les analyses web dans une table dédiée ;
- [x] ne pas enregistrer un message après un échec LLM ;
- [x] analyser l’offre avec le profil et les faits mémorisés ;
- [x] réunir les questions déterministes et LLM ;
- [x] mémoriser les réponses explicites ;
- [x] recalculer le match ;
- [x] exiger une validation humaine avant génération ;
- [x] faire produire au LLM un brouillon structuré uniquement ;
- [x] exécuter le contrôle factuel existant ;
- [x] utiliser le renderer Python AltaCV existant ;
- [x] compiler le CV et la lettre dans le service du dépôt `CV` ;
- [x] permettre une révision suivie d’un nouveau contrôle et d’une recompilation.

## Backend NestJS

- [x] conserver les protections JWT et administrateur ;
- [x] ajouter un client interne vers le service du dépôt `CV` ;
- [x] transmettre uniquement le jeton interne, jamais les clés provider ;
- [x] conserver MongoDB pour le suivi des candidatures ;
- [x] filtrer les candidatures par utilisateur ;
- [x] conserver l’identifiant du run du moteur CV ;
- [x] proxyfier les téléchargements PDF ;
- [x] refuser un téléchargement avant compilation ;
- [x] conserver les notes et statuts privés ;
- [x] proposer puis appliquer séparément une mise à jour du CV public.

## CV public

- [x] ne pas modifier le HTML ou le CSS des pages publiques ;
- [x] préparer un profil public complet proposé ;
- [x] afficher un résumé des modifications ;
- [x] exiger une confirmation explicite ;
- [x] utiliser le service CV existant pour appliquer les données ;
- [x] ne jamais publier automatiquement une candidature ciblée.

## Providers et secrets

- [x] réutiliser les variables propres au registre multi-provider du dépôt `CV` ;
- [x] supprimer les anciennes variables génériques inventées dans GG-Project ;
- [x] ne transmettre aucune clé provider au frontend ;
- [x] ne transmettre aucune clé provider au backend NestJS ;
- [x] ne commiter aucune clé réelle ;
- [ ] configurer localement un jeton interne long ;
- [ ] configurer localement au moins une vraie clé provider ;
- [ ] configurer les secrets de production hors Git.

## Docker et réseaux

- [x] ajouter un Dockerfile interne au dépôt `CV` ;
- [x] exécuter le service sous un utilisateur non privilégié ;
- [x] supprimer les capabilities et interdire les nouveaux privilèges ;
- [x] conserver des volumes séparés pour la mémoire et les aperçus ;
- [x] utiliser le profil Compose `cv-agent` ;
- [x] utiliser le réseau `local` en développement ;
- [x] utiliser le réseau `internal` en production ;
- [ ] obtenir une validation Compose verte pour les deux environnements ;
- [ ] construire réellement l’image complète avec TeX Live ;
- [ ] vérifier le healthcheck du conteneur.

## Tests automatisés

### Dépôt CV

- [x] refus sans jeton interne ;
- [x] refus avec un mauvais jeton ;
- [x] erreur claire si la configuration interne manque ;
- [x] persistance du chat après succès ;
- [x] absence de persistance après échec LLM ;
- [x] persistance des runs web ;
- [x] analyse créée sans document prématuré ;
- [x] validation humaine obligatoire ;
- [x] compilation des sources Python ;
- [ ] confirmer la dernière exécution verte après tous les pointeurs de sous-modules.

### Backend NestJS

- [x] tests du client interne ;
- [x] tests des routes privées ;
- [x] tests du parcours analyse, réponses, génération et révision ;
- [x] tests d’isolation par utilisateur ;
- [x] tests de téléchargement ;
- [x] tests de proposition et application publique ;
- [ ] confirmer le build final ;
- [ ] confirmer les tests ciblés finaux ;
- [ ] confirmer le seuil de couverture final.

### Frontend Angular

- [x] tests du service HTTP ;
- [x] tests du registre de modèles ;
- [x] tests de l’analyse ;
- [x] tests des questions et réponses ;
- [x] tests de confirmation avant génération ;
- [x] tests de révision ;
- [x] tests de téléchargement ;
- [x] tests de mise à jour publique ;
- [x] tests i18n ;
- [ ] confirmer le seuil final de 95 % sur les quatre métriques.

## Validation manuelle obligatoire

- [ ] démarrer le profil agent avec une vraie clé non commitée ;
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

La PR doit rester en brouillon tant que toutes les CI finales ne sont pas vertes, que l’image complète n’est pas construite et que le parcours réel avec une clé provider et des PDF vérifiés n’a pas été exécuté.
