# Cybersecurity Action Plan

Date de cadrage initial : `2026-07-12`

## Objectif

Définir un cadre cybersécurité opérationnel pour `GG-Project`, orienté :

- réduction de la surface d'attaque ;
- détection d'activité hostile ;
- validation contrôlée des défenses ;
- préparation à l'incident ;
- traçabilité des preuves d'exécution.

Ce document sert de phase de cadrage. Il ne remplace pas les contrôles techniques déjà présents ; il structure leur usage et les prochains lots.

## Actifs critiques

### Niveau P1

- `personal-cloud-api`
  - auth, sessions, MFA, routes admin, uploads, accès croisés
- `personal-cloud-infra`
  - Traefik, exposition réseau, profils optionnels, Docker runtime
- secrets runtime
  - `JWT_SECRET`, `REFRESH_SECRET`, `SESSION_SECRET`, secrets Mongo/Redis/Mailu/Vaultwarden/Traefik
- données persistées
  - Mongo, volumes `storage_*`, `vaultwarden_data`
- accès d'administration
  - compte admin app, accès infra, accès reverse proxy, accès Vaultwarden

### Niveau P2

- `personal-cloud-front`
  - flux auth, callbacks OAuth, logique d'accès
- intégrations externes
  - Google OAuth / Gmail
  - SMTP / Mailu
  - Vaultwarden bridge
- journaux et rapports sécurité
  - `docs/security/*.log`
  - rapports `pentest-final`, `security-audit`, `dast`

### Niveau P3

- automatisations de confort
  - cron d'audit
  - rotation locale outillée
  - scripts d'assistance et de revue

## Menaces prioritaires

### P1

- compromission d'un secret actif encore valable
- exposition publique involontaire d'un service sensible
- élévation de privilège vers admin
- accès croisé entre utilisateurs
- perte ou impossibilité de restauration après incident
- compromission d'un composant d'authentification ou de session

### P2

- brute-force / credential stuffing sur auth ou Vaultwarden
- fuite d'informations sensibles dans erreurs, logs ou rapports
- abus des endpoints publics ou uploads
- détournement d'un flux OAuth ou d'un token de refresh
- abus d'un module optionnel exposé sans nécessité

### P3

- reconnaissance opportuniste automatisée
- scans Internet non ciblés
- charge parasite sur endpoints publics non critiques

## Hypothèses de confiance

Hypothèses acceptées à ce stade :

- l'hôte Docker reste sous contrôle administrateur légitime ;
- les dépôts GitHub restent accessibles uniquement aux parties autorisées ;
- les images et paquets utilisés ne sont pas compromis au moment de leur installation ;
- la résolution DNS et le reverse proxy sont configurés par l'équipe projet ;
- les secrets non versionnés sont gérés hors dépôt ;
- les services externes Google / mail restent des dépendances de confiance partielles, donc à surveiller et cloisonner.

Hypothèses à ne pas considérer comme acquises :

- un token historiquement exposé serait forcément révoqué ;
- un service optionnel non utilisé serait forcément inoffensif ;
- un honeypot serait "sûr par nature" ;
- un backup validé une fois serait suffisant sans revalidation périodique.

## Priorités opérationnelles

### P1 — à traiter avant toute sophistication

- terminer la rotation manuelle restante hors repo :
  - révocation du `GITHUB_API_TOKEN` exposé
  - régénération du `GOOGLE_CLIENT_SECRET`
- confirmer le durcissement effectif d'exposition prod :
  - Traefik
  - modules optionnels
  - services sensibles
- structurer la détection :
  - logs sécurité utiles
  - preuves d'exécution
  - revues périodiques

### P2 — à traiter ensuite

- cartographie d'attaque exploitable
- validation offensive contrôlée consolidée
- cadrage et architecture d'isolement pour honeypots

### P3 — après socle stable

- déploiement éventuel de honeypots basse interaction
- enrichissement des scénarios DAST / tests externes
- industrialisation des revues hebdomadaires/mensuelles

## Critères de succès par phase

### Phase 1 — cadrage

- actifs critiques listés
- menaces priorisées
- hypothèses de confiance explicites
- priorités `P1/P2/P3` figées

### Phase 2 — surface d'attaque

- cartographie des points d'entrée publiée
- routes sensibles et services exposés identifiés
- profils optionnels et dépendances externes reliés aux risques

### Phase 3 — durcissement

- checklist `PASS/WARN/FAIL` disponible
- secrets exposés restants traités ou explicitement suivis
- cohérence hôte / reverse proxy / modules optionnels vérifiée

### Phase 4 — détection

- événements critiques définis
- emplacement des logs et rapports documenté
- preuve de revue périodique définie

### Phase 5 — validation offensive

- scénarios de test listés
- critères `PASS/FAIL` définis
- rapport consolidé de campagne produit

### Phase 6 — réponse à incident

- procédures de rotation, confinement et restauration documentées
- ordre d'action incident explicite
- preuves minimales post-incident définies

### Phase 7 — honeypots

- stratégie documentée
- isolement réseau/documentaire validé
- aucun secret ni volume critique partagé
- journalisation exploitable confirmée

## Contraintes spécifiques honeypot

Les honeypots restent autorisés seulement si :

- basse interaction ;
- activables explicitement ;
- réseau séparé ou cloisonnement strict ;
- pas d'accès DB/API interne sensible ;
- pas de secrets de prod ;
- logs dédiés ;
- possibilité de désactivation immédiate ;
- impact nul sur le cœur applicatif.

Les honeypots sont interdits si :

- ils partagent des volumes applicatifs ;
- ils dépendent d'identités réelles ;
- ils augmentent la surface publique sans journalisation exploitable ;
- ils deviennent eux-mêmes un service "oublié".

## Décision de suite

Ordre recommandé pour la suite immédiate :

1. produire `docs/security/ATTACK_SURFACE_REVIEW.md`
2. produire une checklist de durcissement consolidée
3. cadrer `docs/security/HONEYPOT_STRATEGY.md` avant toute implémentation

## Références existantes

- `TODO_CYBERSECURITE_GG_PROJECT.md`
- `docs/security/PHASE0_SECURITY_CARTOGRAPHY.md`
- `docs/security/NETWORK_PROD_VERIFICATION.md`
- `docs/security/EXPOSED_SECRETS_ROTATION_CHECKLIST.md`
- `docs/security/BACKUP_RESTORE_SCOPE.md`
