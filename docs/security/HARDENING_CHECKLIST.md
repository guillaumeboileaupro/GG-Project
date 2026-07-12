# Hardening Checklist

Date: 2026-07-12
Scope: `GG-Project` root + `personal-cloud-api` + `personal-cloud-infra`

## Objectif

Consolider les vérifications de durcissement préventif avant la phase de détection et la validation offensive.

## Synthèse

| Contrôle | Statut | Preuves | Action restante |
| --- | --- | --- | --- |
| Cohérence `ufw` / `fail2ban` / services exposés | `WARN` | `NETWORK_PROD_VERIFICATION.md` confirme que la prod n'expose que `80/443`; les scripts `setup_host_hardening.sh` et `setup_fail2ban_vaultwarden.sh` posent un cadre cohérent (`ufw` deny incoming, `fail2ban` SSH/Vaultwarden). | Capturer un état runtime daté de l'hôte (`ufw status`, `fail2ban-client status`) et l'archiver dans les preuves d'audit. |
| Headers sécurité API / proxy | `PASS` | `security.middleware.ts` pose CSP, HSTS, `X-Frame-Options`, `Referrer-Policy`, `Permissions-Policy`; `middlewares.yml` ajoute des headers Traefik et `NETWORK_PROD_VERIFICATION.md` confirme leur chargement en prod. | Aucune avant phase 5, sauf revalidation automatique pendant les audits offensifs. |
| Rate-limit, cookies, CSRF, CORS, sessions et flags prod | `PASS` | `security.middleware.ts` applique rate-limit, cookie CSRF, contrôle d'origine, cookies `secure` en prod; `config.ts` impose `FORCE_HTTPS`, `STRICT_ORIGIN_CHECK`, `REQUIRE_ADMIN_MFA` et une allow-list CORS; `NETWORK_PROD_VERIFICATION.md` confirme ces drapeaux en prod. | Maintenir les tests existants et rejouer les contrôles en phase 5. |
| Isolation des modules optionnels en production | `PASS` | `NETWORK_PROD_VERIFICATION.md` confirme que Mailu (`mail`), Dozzle (`ops`) et Vaultwarden (`vault`) restent derrière des profils Compose et ne sont pas lancés par défaut en prod. | Vérifier à chaque ajout de service qu'aucun profil optionnel ne redevient implicite. |
| Révocation complète des secrets exposés hors repo | `FAIL` | `EXPOSED_SECRETS_ROTATION_CHECKLIST.md` confirme la rotation locale de nombreux secrets runtime, mais laisse des actions manuelles ouvertes sur `GITHUB_API_TOKEN`, `GOOGLE_CLIENT_SECRET`, reauthentification Google et vérification Mailu/SMTP. | Terminer les révocations externes et consigner la date de clôture dans le checklist de rotation. |
| Rotation périodique des secrets et accès | `PASS` | `PASSWORD_MANAGER_POLICY.md` définit une rotation à `90 jours` pour les secrets partagés et une rotation en fenêtre de maintenance pour les secrets à fort impact (`JWT_SECRET`, `REFRESH_SECRET`, `SESSION_SECRET`, `VAULTWARDEN_ADMIN_TOKEN`). | Transformer cette politique en rappel opérationnel si elle n'est pas encore automatisée. |
| Politique d'accès admin et comptes techniques dormants | `WARN` | `auth.service.ts` bloque le bootstrap admin si `ADMIN_EMAIL`/`ADMIN_PASSWORD` sont absents ou trop faibles et impose la MFA admin quand `REQUIRE_ADMIN_MFA=true`; `config.ts` active cette exigence en prod. | Produire un inventaire daté des comptes techniques, vérifier les comptes dormants et décider explicitement si `BOOTSTRAP_ADMIN_ENABLED` doit rester utilisable hors onboarding. |

## Détail par bloc

### 1. Réseau et protections hôte

- Les services exposés côté prod sont limités à `80/443`.
- La stratégie déclarative de durcissement hôte est cohérente avec cette exposition.
- Il manque encore une preuve runtime datée montrant l'état réel de `ufw` et `fail2ban` sur l'hôte en service.

Conclusion: `WARN`

### 2. Headers, sessions et protections web

- Le backend applique les headers de sécurité applicatifs.
- Traefik applique en plus des middlewares réseau et de limitation.
- Les protections CSRF, origin check, rate-limit et drapeaux prod sont présentes et déjà recoupées avec la configuration.

Conclusion: `PASS`

### 3. Cloisonnement des services optionnels

- Les briques non indispensables au coeur applicatif ne sont pas démarrées par défaut en prod.
- Le dashboard Traefik reste derrière authentification.
- Dozzle n'ouvre pas de port hôte direct en prod.

Conclusion: `PASS`

### 4. Secrets, rotation et comptes à privilège

- La rotation locale des secrets applicatifs a déjà été réalisée.
- La clôture complète de la fuite historique n'est pas encore prouvée pour tous les accès externes.
- La politique de rotation existe, mais l'inventaire opérationnel des comptes techniques dormants reste à produire.

Conclusion:

- Secrets exposés hors repo: `FAIL`
- Rotation périodique: `PASS`
- Accès admin / comptes dormants: `WARN`

## Actions pour fermer les statuts non verts

1. Ajouter une preuve datée `ufw` / `fail2ban` dans `docs/security/`.
2. Clore les actions manuelles de `EXPOSED_SECRETS_ROTATION_CHECKLIST.md` avec date, responsable et résultat.
3. Produire une liste datée des comptes techniques et administratifs encore actifs.
4. Décider si le bootstrap admin doit être désactivé en régime nominal et documenter la règle.
