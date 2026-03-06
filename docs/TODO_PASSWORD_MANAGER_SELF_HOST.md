# TODO - Password Manager Self-Host (Maison)

Date: 2026-03-02
Contexte: hebergement a la maison, zero cloud obligatoire.

## Objectif

- Avoir un coffre de mots de passe utilisateur avec extension navigateur.
- Avoir une generation de mots de passe forts.
- Avoir un plan de rotation automatisee pour secrets techniques (DB/API/tokens).
- Avoir des sauvegardes, reprise, et audit.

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
- [ ] Creer compte admin et 2 comptes test.
- [ ] Installer extension navigateur sur 2 navigateurs (PC + mobile).
- [ ] Activer 2FA pour admin (TOTP).
- [ ] Importer 5 comptes critiques et verifier autofill.
- [ ] Verifier generation d'un mot de passe 24+ chars.

## TODO 1 jour (securite + ops)

- [ ] Creer politique mot de passe (longueur, reuse, rotation).
- [ ] Activer passkeys pour comptes compatibles.
- [ ] Configurer sauvegarde quotidienne chiffree du coffre.
- [ ] Configurer restauration test sur environnement de test.
- [ ] Segmenter reseau Docker (service coffre isole).
- [ ] Mettre rate-limit et fail2ban sur routes auth si applicable.
- [ ] Ajouter monitoring: uptime + erreurs auth + espace disque.
- [ ] Documenter runbook "reset compte + recuperation".

## TODO 1 semaine (durcissement)

- [ ] Rotation technique automatisee (DB/API keys) avec fenetre de maintenance.
- [ ] Double validation pour actions admin sensibles.
- [ ] Plan de reprise sinistre: perte machine, perte disque, restauration complete.
- [ ] Test annuel de rotation master secret + certificats TLS.
- [ ] Journalisation securisee et revue hebdo des acces admin.
- [ ] Test d'intrusion interne cible sur auth et coffre.

## Commandes de base (exploitation)

```bash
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
- [ ] Autofill navigateur OK.
- [ ] 2FA admin active et testee.
- [ ] Backup + restore testes avec succes.
- [ ] Rotation technique executee au moins 1 fois en preprod.
- [ ] Procedure ecrite disponible dans docs/.

## Risques connus

- Sans rotation technique automatisee, les secrets longs restent statiques trop longtemps.
- Sans second disque/RAID reel, une panne disque peut impacter le coffre et les backups locaux.
- Sans test de restore, une sauvegarde n'est pas une garantie.
