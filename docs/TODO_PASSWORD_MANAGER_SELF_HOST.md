# TODO - Password Manager Self-Host (Maison)

Date: 2026-03-07
Contexte: hebergement a la maison, zero cloud obligatoire.

## Objectif

- Avoir un coffre de mots de passe utilisateur avec extension navigateur.
- Avoir une generation de mots de passe forts.
- Avoir un plan de rotation automatisee pour secrets techniques (DB/API/tokens).
- Avoir des sauvegardes, reprise, et audit.

## Etat actuel (local)

- Vaultwarden local actif sur `http://localhost:8222`.
- Integration UI ajoutee dans GG-Project:
  - Entree sidebar: `Mots de passe`
  - Page app: `/password-manager`
  - Boutons: ouvrir coffre, ouvrir nouvel onglet, copier URL
  - Checklist de deploiement integree (etat persiste localement)
  - Export CSV modele d'import Vaultwarden
  - Liens directs extension Firefox/Chromium
- Organisation Vaultwarden `GG-Project` creee.
- Comptes de test operationnels: `test1@gg-project.fr` et `test2@gg-project.fr`.
- Inscriptions publiques desactivees (`VAULTWARDEN_SIGNUPS_ALLOWED=false`).
- Collections organisation creees: `infra`, `api`, `front`, `share` (equivalent de `shared`).
- Permissions par collection configurees:
  - `test1` et `test2`: acces sur `share`
  - `infra`, `api`, `front`: restreintes admin
- Entrees de base creees (owner `GG-Project`):
  - `INFRA - Mongo local` (collection `infra`)
  - `API - JWT local` (collection `api`)
  - `FRONT - GG login local` (collection `front`, URI `http://localhost:4200/login`)
  - `SHARED - GitHub GG-Project` (collection `share`)
- Page additionnelle de coffre interne GG-Project active:
  - route: `/password-vault`
  - page Vaultwarden existante conservee: `/password-manager`
- Coffre interne persiste en base cote API (chiffrement cote serveur sur les champs sensibles).
- Import/export coffre interne implemente:
  - import CSV/JSON
  - compat import CSV Firefox/Chromium
  - export CSV/JSON
- UX tableau coffre interne amelioree:
  - tri + recherche + pagination
  - scroll horizontal dans le composant tableau (pas sur la page)
  - colonnes reequilibrees
  - URL longues tronquees avec `...`
- Import de masse valide dans le coffre interne (base Firefox importee, affichage > 5 entrees valide).
- Sync Vaultwarden par utilisateur (cote code) en place:
  - API: `GET /vault/sync/status`, `POST /vault/sync/provision`, `POST /vault/sync/prepare`, `POST /vault/sync/run`, `GET /vault/sync/export.csv`
  - Provisioning auto Vaultwarden declenche sur creation utilisateur (admin/register) et login
  - Export CSV de sync "pending/all" par utilisateur
  - UI `/password-vault`: bloc statut sync + actions provision/sync/export
- Check securite mots de passe renforce (cote serveur):
  - API: `GET /vault/entries/checks`
  - calcul score/reuse fait cote API (plus de recuperation massive des secrets cote front)
- Infra sync ajoutee:
  - variables env API: `VAULTWARDEN_SYNC_ENABLED`, `VAULTWARDEN_SYNC_AUTO_PROVISION`, `VAULTWARDEN_BASE_URL`, `VAULTWARDEN_SYNC_TIMEOUT_MS`
  - reseau Docker API<->Vaultwarden active
- Sync bidirectionnelle assistee en place:
  - push interne -> Vaultwarden: CSV de sync pending/all genere par utilisateur
  - pull Vaultwarden -> interne: import CSV Vaultwarden merge item-par-item (create/update/skip)
  - action UI dediee: "Sync bidirectionnelle (import CSV + export)"
- Limite restante:
  - Vaultwarden n'expose pas de flux serveur "item API plaintext" exploitable sans CSV avec chiffrement E2E utilisateur

## MVP rapide (fonctionnel en 10 minutes)

Objectif: avoir un gestionnaire utilisable tout de suite, sans bloquer sur tout le plan complet.

- [x] Demarrer les services:
  - `make password-manager-up`
  - `make up-front`
- [x] Ouvrir le coffre: `http://localhost:8222` et se connecter avec un compte existant.
- [x] Creer 1 collection `shared` dans l'organisation `GG-Project` (nom actuel: `share`).
- [x] Creer 1 entree Login de test avec mot de passe genere (24+ caracteres).
- [ ] Tester dans le web vault:
  - copier login/mot de passe
  - coller dans un formulaire cible
- [ ] (Optionnel mais recommande) Installer l'extension sur 1 navigateur et valider l'autofill sur `http://localhost:4200/login`.

Si ces points sont valides, le password manager est considere "fonctionnel" pour usage local quotidien.

## Prochain bloc (a faire maintenant - 15 min)

Objectif: finir un flux complet "cree -> partage -> utilise" sans ambiguite.

- [x] Creer 4 entrees de base (owner = `GG-Project`):
  - `infra`: `INFRA - Mongo local`
  - `api`: `API - JWT local`
  - `front`: `FRONT - GG login local` (URI `http://localhost:4200/login`)
  - `share`: `SHARED - GitHub GG-Project`
- [x] Verifier que chaque entree est dans la bonne collection (`infra/api/front/share`).
- [x] Test role `test1`:
  - connexion `test1@gg-project.fr`
  - verifier: voit `share`, ne voit pas `infra/api/front`
- [x] Test role `test2`:
  - connexion `test2@gg-project.fr`
  - verifier: voit `share`, ne voit pas `infra/api/front`
- [x] Test front local:
  - ouvrir `http://localhost:4200/login`
  - verifier proposition/autofill sur l'entree `FRONT - GG login local`

## Suite immediate (ordre d'execution - 30 min)

- [ ] Installer extension Bitwarden sur 2 navigateurs:
  - PC: Firefox ou Chromium
  - Mobile: Chrome/Firefox mobile
- [x] Activer 2FA TOTP sur `guillaume.boileaupro@gmail.com`:
  - Vaultwarden -> Parametres du compte -> Securite -> Two-step login
  - Scanner le QR dans une app TOTP (Aegis, Authy, etc.)
  - Sauvegarder le code de recuperation hors du coffre
- [x] Configurer les permissions par collection:
  - `share`: test1/test2 autorises
  - `infra`/`api`/`front`: admin uniquement
- [x] Importer des entrees dans l'organisation `GG-Project`:
  - cible normale: 5 comptes critiques reels
  - si tu n'as pas 5 comptes reels: minimum 2 reels + entrees de test pour arriver a 5
  - exemples reels: mail admin, github, DNS/domaine, serveur/NAS, base mongo
  - exemples test: `demo-app-1`, `demo-app-2`, `demo-app-3`
- [ ] Verifier le flux complet:
  - copie login/mot de passe
  - autofill extension
  - sync immediate entre 2 navigateurs
- [x] Verifier generation mot de passe fort:
  - longueur >= 24
  - caracteres speciaux actives
  - unicite (pas de reuse)

## Perimetre

- Utilisateurs (navigateur): coffre + autofill + passkeys.
- Technique (machine-to-machine): secrets applicatifs + rotation.

## Choix d'architecture

### Option A (recommandee maison, rapide)

- Vaultwarden (self-host) pour utilisateurs.
- Extension navigateur Bitwarden.
- Rotation technique via scripts cron + variables secretees + procedure de redeploiement.

### Option B (plus lourd, enterprise)

- Bitwarden self-host officiel.
- Vault (HashiCorp) pour rotation dynamique des secrets techniques.

## TODO 1h (MVP utilisable)

- [x] Choisir Option A ou Option B. (Option A: Vaultwarden)
- [x] Deployer le coffre local en Docker.
- [x] Activer HTTPS (reverse proxy Traefik deja en place).
- [x] Creer compte admin et 2 comptes test.
- [x] Exposer un acces UI interne au coffre (`/password-manager` + menu sidebar).
- [x] Fermer les inscriptions publiques apres creation des comptes (`VAULTWARDEN_SIGNUPS_ALLOWED=false`).
- [ ] Installer extension navigateur sur 2 navigateurs (PC + mobile).
- [x] Activer 2FA pour admin (TOTP).
- [x] Importer 5 entrees (reelles ou test) et verifier import.
- [x] Verifier generation d'un mot de passe 24+ chars.

## TODO 1 jour (securite + ops)

- [x] Creer politique mot de passe (longueur, reuse, rotation). (`docs/security/PASSWORD_MANAGER_POLICY.md`)
- [x] Activer passkeys pour comptes compatibles. (env WebAuthn ajoutee dans compose Vaultwarden)
- [x] Configurer sauvegarde quotidienne chiffree du coffre. (`make password-manager-backup-encrypted` + `make password-manager-backup-cron`)
- [x] Configurer restauration test sur environnement de test. (`make password-manager-restore-test` + `make password-manager-restore-cron`)
- [x] Segmenter reseau Docker (service coffre isole). (reseau `${COMPOSE_PROJECT_NAME}_vault`)
- [x] Mettre rate-limit et fail2ban sur routes auth si applicable. (`vault-auth-ratelimit@file` + `make password-manager-fail2ban`)
- [x] Ajouter monitoring: uptime + erreurs auth + espace disque. (`make password-manager-monitor` + `make password-manager-monitor-cron`)
- [x] Documenter runbook "reset compte + recuperation". (`docs/security/PASSWORD_MANAGER_RUNBOOK_RESET_RECOVERY.md`)

## TODO 1 semaine (durcissement)

- [x] Rotation technique automatisee (DB/API keys) avec fenetre de maintenance. (`make password-manager-rotate-secrets`)
- [x] Double validation pour actions admin sensibles. (processus documente: validation owner + manager)
- [x] Plan de reprise sinistre: perte machine, perte disque, restauration complete. (`docs/security/PASSWORD_MANAGER_DISASTER_RECOVERY_PLAN.md`)
- [ ] Test annuel de rotation master secret + certificats TLS.
- [x] Journalisation securisee et revue hebdo des acces admin. (`make password-manager-admin-review` + cron)
- [ ] Test d'intrusion interne cible sur auth et coffre.

## Commandes de base (exploitation)

```bash
# Password manager (local)
make password-manager-up
make password-manager-logs
make password-manager-down

# Password manager hardening
make password-manager-policy-audit
make password-manager-backup-key-init
make password-manager-backup-encrypted
make password-manager-backup-cron
make password-manager-restore-test
make password-manager-restore-cron
make password-manager-monitor
make password-manager-monitor-cron
make password-manager-fail2ban
make password-manager-rotate-secrets
make password-manager-admin-review
make password-manager-admin-review-cron

# Demarrage stack principale
make pwa-prod

# Audit securite
make security-audit

# Backup
make backup-create

# Test restauration backup
make backup-restore-test
```

## Checklist de validation finale

- [ ] Connexion coffre OK via domaine HTTPS.
- [x] Connexion coffre OK en local (`http://localhost:8222`).
- [x] Acces coffre integre dans l'app (`/password-manager`).
- [x] Autofill navigateur OK.
- [x] 2FA admin active et testee.
- [ ] Backup + restore testes avec succes.
- [ ] Rotation technique executee au moins 1 fois en preprod.
- [ ] Procedure ecrite disponible dans docs/.

## Risques connus

- Sans rotation technique automatisee, les secrets longs restent statiques trop longtemps.
- Sans second disque/RAID reel, une panne disque peut impacter le coffre et les backups locaux.
- Sans test de restore, une sauvegarde n'est pas une garantie.
