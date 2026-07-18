# TODO — Finaliser l’agent CV privé de GG-Project

## Objectif exact

La fonctionnalité est terminée uniquement lorsque GG-Project permet de :

- [x] ouvrir une nouvelle page privée `/admin/cv-agent` ;
- [x] utiliser le frontend Angular existant ;
- [x] conserver le thème, les styles et le responsive de GG-Project ;
- [x] proposer les textes en français et en anglais ;
- [x] échanger avec un agent CV personnel ;
- [x] conserver la conversation privée dans MongoDB ;
- [x] utiliser la conversation pour les générations suivantes ;
- [x] fournir une offre complète ;
- [x] demander au modèle un CV LaTeX complet utilisant AltaCV ;
- [x] demander au modèle une lettre de motivation ;
- [x] compiler le CV et la lettre avec LaTeX dans l’API TypeScript ;
- [x] proposer un bouton de téléchargement du CV PDF ;
- [x] proposer un bouton de téléchargement de la lettre PDF ;
- [x] préparer une proposition de mise à jour du CV public ;
- [x] exiger une confirmation avant l’application de cette proposition ;
- [x] conserver l’apparence actuelle des pages publiques `/cv` et `/public/cv` ;
- [ ] obtenir une couverture minimale réelle de 95 % pour les lignes, fonctions, branches et instructions ;
- [ ] rendre ces quatre seuils bloquants dans la CI ;
- [ ] valider le flux complet avec une vraie configuration du fournisseur et de vrais PDF.

## Contraintes absolues

- [x] Aucun fichier Python ajouté à GG-Project.
- [x] Aucun service Streamlit.
- [x] Aucun conteneur Python pour l’agent.
- [x] Aucun service Docker d’agent séparé.
- [x] Aucun port `8501`.
- [x] Aucun sous-domaine `cv-agent`.
- [x] Aucun montage du dépôt Python `guillaumeboileaupro/CV`.
- [x] Aucun fallback silencieux vers un faux générateur de CV.
- [x] Aucune publication automatique d’un CV ciblé sur le CV public.
- [x] Aucune modification du HTML ou du CSS des pages publiques par l’agent.
- [x] Aucune clé d’API commitée.
- [x] Aucune utilisation de `any` ajoutée dans le module.
- [x] Aucune commande LaTeX avec shell escape.
- [x] Aucun `\input`, `\include` ou accès arbitraire au système de fichiers dans un document généré.
- [ ] Aucun mécanisme artificiel de couverture tel que `istanbul ignore`, `c8 ignore` ou exclusion de code métier.

## Architecture actuelle

### Frontend

```text
personal-cloud-front/src/app/features/admin/
  admin-cv-agent-page.component.ts
  admin-cv-agent-page.component.html
  admin-cv-agent-page.component.css
  admin-cv-agent-page.component.spec.ts
  cv-agent.service.ts
  cv-agent.i18n.ts
```

La route privée est :

```text
/admin/cv-agent
```

### API

```text
personal-cloud-api/src/cv-agent/
  cv-agent.module.ts
  cv-agent.controller.ts
  cv-agent.service.ts
  cv-agent-generator.service.ts
  cv-agent-latex.service.ts
  dto/cv-application.dto.ts
  schemas/cv-application.schema.ts
  schemas/cv-agent-session.schema.ts
```

### Collections MongoDB

```text
cv_applications
cv_agent_sessions
```

### Infrastructure

```text
personal-cloud-infra/docker-compose.api-cv-agent.yml
```

Ce fichier complète uniquement l’environnement du service `api` existant.

## Configuration du fournisseur

Les variables suivantes doivent être placées dans le fichier d’environnement privé utilisé par GG-Project :

```env
CV_AGENT_API_URL=
CV_AGENT_API_KEY=
CV_AGENT_MODEL=
```

À vérifier :

- [ ] les trois variables sont présentes en local ;
- [ ] les trois variables sont présentes en production ;
- [ ] la clé n’apparaît dans aucun log ;
- [ ] la clé n’apparaît dans aucune réponse HTTP ;
- [ ] l’URL correspond à un endpoint de chat compatible avec le format utilisé ;
- [ ] le modèle choisi peut retourner un JSON strict et un document LaTeX suffisamment long ;
- [ ] une configuration absente produit un message lisible dans l’interface ;
- [ ] une erreur réseau ou une réponse invalide ne crée pas une candidature partielle.

## Conversation et mémoire

Routes :

```text
GET    /cv-agent/session
POST   /cv-agent/chat
DELETE /cv-agent/session
```

Tests restant à ajouter :

- [ ] création automatique d’une session pour un utilisateur ;
- [ ] récupération de la session du propriétaire ;
- [ ] impossibilité d’accéder à la session d’un autre utilisateur ;
- [ ] ajout du message utilisateur ;
- [ ] ajout de la réponse du modèle ;
- [ ] conservation de l’ordre des messages ;
- [ ] limitation de l’historique à 100 messages ;
- [ ] suppression de la conversation ;
- [ ] suppression simultanée d’une proposition publique en attente ;
- [ ] refus d’un message vide ;
- [ ] refus d’un message dépassant la limite du DTO ;
- [ ] gestion d’une réponse vide du fournisseur.

## Génération du CV et de la lettre

Route :

```text
POST /cv-agent/generate
```

Le modèle doit recevoir :

- le profil général complet ;
- la conversation privée ;
- l’entreprise ;
- le poste ;
- le lien éventuel ;
- le texte complet de l’offre ;
- la langue demandée.

Le modèle doit retourner :

```text
analysis
targetedCv
coverLetter
cvTex
letterTex
templateName
```

Contrôles restant à tester :

- [ ] le CV utilise `\documentclass{altacv}` ;
- [ ] le CV contient `\begin{document}` et `\end{document}` ;
- [ ] la lettre est un document LaTeX complet ;
- [ ] le template enregistré est `AltaCV` ;
- [ ] la conversation est transmise à la génération ;
- [ ] le profil général complet est transmis ;
- [ ] une expérience absente du profil ou du chat n’est pas inventée ;
- [ ] une exigence de l’offre n’est pas transformée en compétence ;
- [ ] une réponse entourée de balises JSON est normalisée ;
- [ ] une réponse non JSON est refusée ;
- [ ] un CV sans AltaCV est refusé ;
- [ ] une lettre vide est refusée ;
- [ ] une erreur fournisseur est renvoyée clairement ;
- [ ] aucun document partiel n’est enregistré après un échec.

## Compilation LaTeX

Routes :

```text
GET /cv-agent/:id/download/cv
GET /cv-agent/:id/download/letter
```

Tests restant à ajouter :

- [ ] compilation d’un CV AltaCV minimal valide ;
- [ ] compilation d’une lettre minimale valide ;
- [ ] réponse HTTP `application/pdf` ;
- [ ] en-tête de téléchargement avec un nom de fichier sûr ;
- [ ] refus d’un document vide ;
- [ ] refus d’un document trop volumineux ;
- [ ] refus d’un CV sans AltaCV ;
- [ ] refus de `\write18` ;
- [ ] refus de `\input` et `\include` ;
- [ ] refus de `\openin`, `\openout`, `\read` et `\write` ;
- [ ] refus d’une commande nécessitant shell escape ;
- [ ] délai maximal de compilation ;
- [ ] taille maximale du PDF ;
- [ ] suppression du répertoire temporaire après succès ;
- [ ] suppression du répertoire temporaire après échec ;
- [ ] téléchargement interdit pour une candidature appartenant à un autre utilisateur.

## Mise à jour du CV public

Routes :

```text
POST /cv-agent/public-profile/propose
POST /cv-agent/public-profile/apply
```

Flux obligatoire :

1. préparer une proposition ;
2. afficher un résumé des changements ;
3. attendre une confirmation explicite ;
4. appliquer le profil complet avec le service CV existant ;
5. vider la proposition en attente.

Tests restant à ajouter :

- [ ] proposition à partir de la conversation seule ;
- [ ] proposition à partir d’une instruction complémentaire ;
- [ ] refus sans conversation ni instruction ;
- [ ] profil proposé complet et conforme à la structure existante ;
- [ ] résumé des changements non vide ;
- [ ] aucune application sans proposition ;
- [ ] appel du service CV existant lors de l’application ;
- [ ] suppression de la proposition après application ;
- [ ] conservation de l’apparence des pages publiques ;
- [ ] comparaison des données avant et après ;
- [ ] absence de modification publique lors de la génération d’une candidature ciblée.

## Frontend et style

La page doit continuer à utiliser :

```text
var(--surface)
var(--surface-2)
var(--border)
var(--text)
var(--muted)
var(--accent)
var(--ok)
var(--danger)
```

À vérifier :

- [x] aucune palette parallèle ;
- [x] aucune police spécifique ;
- [x] mêmes cartes que l’administration ;
- [x] mêmes boutons que les autres formulaires ;
- [x] responsive mobile ;
- [x] thème clair et sombre hérité du projet ;
- [x] textes français et anglais ;
- [x] aucun texte principal de l’agent limité au français ;
- [x] deux boutons séparés pour le CV et la lettre ;
- [x] confirmation avant suppression ;
- [x] confirmation avant mise à jour publique ;
- [ ] tests des états de chargement ;
- [ ] tests des erreurs de chat ;
- [ ] tests des erreurs de génération ;
- [ ] tests des téléchargements ;
- [ ] tests de la proposition publique ;
- [ ] tests de l’application publique ;
- [ ] tests du changement de langue ;
- [ ] tests de la confirmation et de l’annulation.

## Couverture minimale obligatoire

Le seuil minimal est de 95 % pour chacune des métriques suivantes :

```text
lines:      95 %
functions:  95 %
branches:   95 %
statements: 95 %
```

Le seuil concerne tout le code exécutable ajouté ou modifié pour l’agent CV, notamment :

### API

```text
src/cv-agent/cv-agent.controller.ts
src/cv-agent/cv-agent.service.ts
src/cv-agent/cv-agent-generator.service.ts
src/cv-agent/cv-agent-latex.service.ts
```

### Frontend

```text
src/app/features/admin/admin-cv-agent-page.component.ts
src/app/features/admin/cv-agent.service.ts
src/app/features/admin/cv-agent.i18n.ts
```

À faire impérativement :

- [ ] ajouter les seuils Jest explicites pour le module API ;
- [ ] ajouter les seuils Karma explicites pour le frontend ;
- [ ] lancer la couverture API dans la CI ;
- [ ] lancer la couverture frontend dans la CI ;
- [ ] faire échouer la CI dès qu’une seule métrique vaut moins de 95 % ;
- [ ] écrire les tests manquants au lieu d’exclure le code ;
- [ ] publier les pourcentages exacts dans le compte rendu final.

La CI verte actuelle sans mesure bloquante de couverture ne valide pas encore cette exigence.

## Commandes de validation

```bash
cd personal-cloud-api
npm ci
npm run build
npm run lint
npm run test:cov -- --runInBand

cd ../personal-cloud-front
npm ci
npm run build
npm run lint
npm run test -- --watch=false --browsers=ChromeHeadless --code-coverage
```

Vérification Docker :

```bash
docker compose \
  --env-file personal-cloud-infra/.env \
  -f personal-cloud-infra/docker-compose.local.yml \
  -f personal-cloud-infra/docker-compose.api-cv-agent.yml \
  config
```

## Validation manuelle obligatoire

- [ ] démarrer la stack locale avec le fournisseur configuré ;
- [ ] envoyer une information à l’agent ;
- [ ] vérifier qu’elle reste après actualisation de la page ;
- [ ] coller une vraie offre ;
- [ ] générer la candidature ;
- [ ] télécharger le CV ;
- [ ] ouvrir le PDF ;
- [ ] vérifier le template AltaCV ;
- [ ] vérifier que le CV tient sur deux pages au maximum ;
- [ ] télécharger et ouvrir la lettre ;
- [ ] vérifier l’absence de faits inventés ;
- [ ] vérifier que le CV public n’a pas changé ;
- [ ] préparer une proposition de mise à jour publique ;
- [ ] vérifier le résumé ;
- [ ] annuler une première fois et vérifier l’absence de modification ;
- [ ] confirmer ensuite l’application ;
- [ ] vérifier les nouvelles informations publiques ;
- [ ] vérifier que l’apparence publique est strictement identique.

## État actuel honnête

- [x] build API réussi dans la CI ;
- [x] lint API réussi dans la CI ;
- [x] tests API actuels réussis dans la CI ;
- [x] build frontend réussi dans la CI ;
- [x] lint frontend réussi dans la CI ;
- [x] tests frontend actuels réussis dans la CI ;
- [ ] couverture exacte à 95 % mesurée ;
- [ ] seuils de couverture bloquants ;
- [ ] compilation réelle d’un CV avec une vraie réponse fournisseur ;
- [ ] validation manuelle du PDF AltaCV ;
- [ ] validation manuelle de la lettre ;
- [ ] validation manuelle de la mise à jour publique ;
- [ ] PR prête à être fusionnée.

Ne jamais annoncer un niveau de couverture, une compilation PDF réelle ou une validation manuelle comme réussi sans l’avoir réellement exécuté et observé.
