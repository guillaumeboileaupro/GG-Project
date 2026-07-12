# TODO cybersécurité — GG-project

## Objectif

Transformer l'état sécurité actuel de `GG-Project` en programme cybersécurité exploitable et suivi dans le temps.

Le but n'est pas seulement de "faire un audit", mais de:

- réduire la surface d'attaque ;
- détecter plus vite une tentative d'intrusion ;
- valider les défenses par des contrôles reproductibles ;
- préparer une réponse à incident réaliste ;
- documenter des preuves d'exécution.

---

## Point de départ

Base déjà disponible dans le dépôt :

- `make env-audit`
- `make security-audit`
- `make network-exposure-check`
- `make domain-dns-check`
- `make pentest-final`
- rotation locale des secrets runtime
- backup / restore Mongo
- restore de volumes sur emplacement séparé
- durcissement hôte (`ufw`, `fail2ban`)
- docs sécurité déjà présentes dans `docs/security/`

Conclusion :

- on ne repart pas de zéro ;
- le prochain travail doit surtout structurer, compléter et automatiser ;
- les honeypots doivent rester un complément de détection, pas un substitut au durcissement réel.

---

## Règles de travail

- avancer par phases courtes ;
- produire une sortie vérifiable pour chaque phase ;
- éviter les mesures "cosmétiques" non testables ;
- privilégier les contrôles reproductibles via scripts, `make`, rapports ou docs datées ;
- ne jamais exposer un honeypot sans isolement réseau, journalisation et plan de revue.

---

## Phase 1 — Cadrage menace / périmètre

Objectif :
définir ce qu'on protège, contre quoi, et dans quel ordre.

Livrable attendu :

- `docs/security/CYBERSECURITY_ACTION_PLAN.md`

Tâches :

- [x] Lister les actifs critiques : API, front, Traefik, Mongo, Redis, Vaultwarden, OAuth Google, secrets runtime, backups.
- [x] Définir les menaces prioritaires : fuite de secrets, brute-force, élévation admin, abus routes publiques, uploads dangereux, OAuth/session, exposition réseau, perte de restauration.
- [x] Définir les hypothèses de confiance : machine hôte, Docker, DNS, reverse proxy, fournisseur OAuth.
- [x] Définir les priorités `P1 / P2 / P3`.
- [x] Définir les critères de succès par phase.

Validation :

- [x] Document de cadrage relu et cohérent avec l'existant du dépôt.

---

## Phase 2 — Revue de surface d'attaque

Objectif :
cartographier la surface réellement exploitable depuis l'extérieur et depuis un compte authentifié.

Livrable attendu :

- `docs/security/ATTACK_SURFACE_REVIEW.md`

Tâches :

- [x] Lister les points d'entrée publics web et API.
- [x] Lister les ports réellement exposés et les profils optionnels associés.
- [x] Lister les routes publiques, auth, admin et upload.
- [x] Lister les dépendances externes sensibles : Google OAuth, SMTP/Mailu, Vaultwarden.
- [x] Identifier les chemins d'escalade possibles : non-auth -> user -> admin -> secret -> persistence.
- [x] Identifier les "faux services morts" ou endpoints oubliés.

Validation :

- [x] Cartographie alignée avec `PHASE0_SECURITY_CARTOGRAPHY.md`, `NETWORK_PROD_VERIFICATION.md` et les compose files.

---

## Phase 3 — Durcissement préventif

Objectif :
réduire l'exposition avant de faire de la validation offensive.

Tâches :

- [x] Vérifier la cohérence `ufw` / `fail2ban` / services exposés.
- [x] Vérifier les headers sécurité côté API / proxy si applicable.
- [x] Revalider rate-limit, cookies, CSRF, CORS, sessions et flags prod.
- [x] Revalider l'isolation des modules optionnels en production.
- [x] Vérifier la révocation complète des secrets exposés hors repo.
- [x] Définir les secrets et accès qui doivent être tournés périodiquement.
- [x] Vérifier la politique d'accès admin et les comptes techniques dormants.
- [x] Créer `docs/security/HARDENING_CHECKLIST.md`.

Validation :

- [x] Checklist de durcissement avec statuts `PASS / WARN / FAIL`.

---

## Phase 4 — Détection / journalisation / preuves

Objectif :
savoir qu'une attaque ou un comportement anormal a eu lieu.

Livrable attendu :

- `docs/security/DETECTION_AND_MONITORING.md`

Tâches :

- [x] Lister les journaux sécurité réellement produits aujourd'hui.
- [x] Vérifier que les erreurs auth/admin sensibles sont tracées sans fuite de secrets.
- [x] Vérifier la conservation et l'emplacement des rapports sécurité.
- [x] Définir les signaux minimums à surveiller : brute-force, refus admin, upload refusé, échec OAuth, fail2ban bans, accès honeypot.
- [x] Définir les preuves d'exécution attendues pour les audits cron.
- [x] Définir une revue périodique des rapports sécurité.
- [x] Créer `docs/security/DETECTION_AND_MONITORING.md`.

Validation :

- [x] La chaîne "événement -> log -> revue" est documentée pour les événements critiques.

---

## Phase 5 — Validation offensive contrôlée

Objectif :
tester les défenses sans improvisation ni destruction.

Tâches :

- [x] Définir les scénarios de test externe : ports, headers, endpoints publics, brute-force limité, routes admin.
- [x] Définir les scénarios authentifiés : escalade de privilège, accès croisé, abus upload, sessions/OAuth.
- [x] Rejouer les scans déjà présents (`security-audit`, `network-exposure-check`, `pentest-final`) dans un rapport consolidé.
- [x] Définir les critères `PASS / FAIL` de chaque scénario.
- [x] Ajouter un journal d'exécution daté des campagnes de validation.
- [x] Créer `docs/security/CONTROLLED_OFFENSIVE_VALIDATION.md`.

Validation :

- [x] Rapport consolidé de validation offensive produit et exploitable.

---

## Phase 6 — Réponse à incident

Objectif :
être capable de contenir, tourner les accès, et restaurer proprement.

Livrable attendu :

- `docs/security/INCIDENT_RESPONSE_RUNBOOK.md`

Tâches :

- [x] Définir la procédure de compromission secrets / token / OAuth.
- [x] Définir la procédure de compromission admin.
- [x] Définir la procédure de compromission Vaultwarden.
- [x] Définir la procédure de restauration applicative et stockage.
- [x] Définir la preuve minimale à conserver après incident.
- [x] Définir l'ordre de priorité: contenir, journaliser, tourner, restaurer, valider.
- [x] Créer `docs/security/INCIDENT_RESPONSE_RUNBOOK.md`.

Validation :

- [x] Runbook lisible, séquencé et cohérent avec les scripts existants.

---

## Phase 7 — Honeypots

Objectif :
ajouter des leurres contrôlés pour améliorer la détection d'activité hostile, sans créer un nouveau risque majeur.

Principe :

- un honeypot ne remplace ni `ufw`, ni `fail2ban`, ni les correctifs, ni les audits ;
- il sert à observer et alerter ;
- il doit être isolé, monitoré et documenté.

Portée recommandée :

- honeypot basse interaction ;
- profil Docker dédié ;
- aucun accès aux volumes applicatifs réels ;
- aucun secret réel ;
- aucun pont direct vers l'API ou la base.

Lots proposés :

### Lot H1 — Cadrage honeypot

- [ ] Définir le ou les types de honeypot utiles : SSH, HTTP, admin panel factice, endpoint leurre.
- [ ] Définir ce qui est interdit : accès DB, secrets, réseau interne sensible, authentification réelle.
- [ ] Définir les objectifs de détection : scan opportuniste, brute-force, requêtes ciblées, bots.

### Lot H2 — Architecture d'isolement

- [ ] Définir un profil Compose dédié `honeypot`.
- [ ] Définir un réseau Docker séparé ou un cloisonnement strict.
- [ ] Définir des volumes de logs dédiés et séparés.
- [ ] Définir les ports potentiellement exposés et leur justification.

### Lot H3 — Journalisation et alerte

- [ ] Définir où vont les logs honeypot.
- [ ] Définir le format minimal des événements: timestamp, source IP, cible, type d'interaction.
- [ ] Définir une revue périodique ou un cron de collecte.
- [ ] Définir les événements qui déclenchent une investigation.

### Lot H4 — Validation et exploitation

- [ ] Vérifier qu'un accès au honeypot ne donne aucun accès à l'application réelle.
- [ ] Vérifier qu'un hit honeypot laisse bien une trace exploitable.
- [ ] Vérifier que l'arrêt du honeypot n'impacte pas les services cœur.
- [ ] Documenter comment activer / désactiver le honeypot proprement.

Validation :

- [ ] Un document `docs/security/HONEYPOT_STRATEGY.md` existe.
- [ ] Le honeypot est isolé, journalisé et activable explicitement.
- [ ] Aucun secret, volume de prod ou service critique n'est partagé avec lui.

---

## Ordre recommandé

Ordre d'exécution conseillé :

1. Phase 1 — cadrage menace
2. Phase 2 — surface d'attaque
3. Phase 3 — durcissement préventif
4. Phase 4 — détection / logs
5. Phase 7 — honeypots
6. Phase 5 — validation offensive
7. Phase 6 — réponse à incident

Pourquoi cet ordre :

- on cadre d'abord ;
- on réduit ensuite l'exposition ;
- on ajoute la détection avant les leurres ;
- on ne déploie un honeypot qu'après avoir défini son isolement ;
- on termine par les scénarios offensifs et la réponse incident.

---

## Prochaine action recommandée

Commencer par :

- [x] Créer `docs/security/CYBERSECURITY_ACTION_PLAN.md`
- [x] Créer `docs/security/ATTACK_SURFACE_REVIEW.md`
- [ ] Décider si le premier honeypot visé doit être `SSH`, `HTTP` ou `admin panel factice`
