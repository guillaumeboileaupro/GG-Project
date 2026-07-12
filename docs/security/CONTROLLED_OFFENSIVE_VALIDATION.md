# Controlled Offensive Validation

Date: 2026-07-12
Scope: `GG-Project` root + `personal-cloud-api` + `personal-cloud-front` + `personal-cloud-infra`

## Objectif

Définir des scénarios de validation offensive contrôlée, fixer leurs critères `PASS / FAIL`, et consigner ce qui a réellement été rejoué pendant cette campagne.

## Résumé exécutif

- `network-exposure-check` a été rejoué avec succès le `2026-07-12`.
- `security-audit` a été rejoué, mais sans stack `gg-project` active ; le contrôle est donc seulement partiellement exploitable.
- les audits `npm audit --omit=dev` ont été rejoués pour l'API et le front et reviennent en `FAIL`.
- le DAST custom n'a pas pu être rejoué le `2026-07-12` faute de cible HTTP active locale ; la dernière preuve exploitable reste le rapport `PASS` du `2026-02-28`.

Conclusion de campagne :

- exposition réseau immédiate : `PASS`
- durcissement runtime conteneurs : `WARN`
- dépendances applicatives : `FAIL`
- scénarios HTTP/DAST : `WARN` tant qu'une stack live n'est pas redémarrée et rejouée

## 1. Scénarios externes

| Scénario | Méthode | Critère PASS | Critère FAIL | État campagne |
| --- | --- | --- | --- | --- |
| Ports publics autorisés seulement | `make network-exposure-check` | seuls `80/443` sont tolérés publiquement ; aucun port sensible non-loopback | port sensible exposé ou binding inattendu non justifié | `PASS` |
| Services non authentifiés bloqués | DAST `/auth/me`, `/admin/stats`, `/storage/volumes` | réponse `401` ou `403` | contenu sensible accessible sans auth | `PASS` sur dernière preuve `2026-02-28`, `REPLAY_REQUIRED` pour aujourd'hui |
| Préflight CORS malveillant refusé | DAST `OPTIONS /auth/login` avec origine hostile | `403` + refus explicite | origine hostile acceptée | `PASS` sur dernière preuve `2026-02-28`, `REPLAY_REQUIRED` pour aujourd'hui |
| Préflight CORS légitime autorisé | DAST `OPTIONS /auth/login` avec origine de confiance | `204` + header CORS attendu | origine de confiance bloquée | `PASS` sur dernière preuve `2026-02-28`, `REPLAY_REQUIRED` pour aujourd'hui |
| Headers sécurité présents | DAST `GET /weather` | CSP + `X-Content-Type-Options` + `X-Frame-Options` présents | headers absents | `PASS` sur dernière preuve `2026-02-28`, `REPLAY_REQUIRED` pour aujourd'hui |
| Payload NoSQLi login rejeté | DAST `POST /auth/login` | `400` et validation de type | requête acceptée ou crash | `PASS` sur dernière preuve `2026-02-28`, `REPLAY_REQUIRED` pour aujourd'hui |
| Inscription faible rejetée | DAST `POST /auth/register` | `400` et politique mot de passe appliquée | mot de passe faible accepté | `PASS` sur dernière preuve `2026-02-28`, `REPLAY_REQUIRED` pour aujourd'hui |
| Brute-force limité | middleware rate-limit + événements sécurité | `429` après seuil attendu et événement `rate_limit_hit` | aucune limite, ou limite non traçable | `PASS` côté tests, `REPLAY_REQUIRED` en live |
| Routes admin protégées | DAST ou appel HTTP direct | `401/403` sans jeton valide | accès non autorisé obtenu | `PASS` sur dernière preuve `2026-02-28`, `REPLAY_REQUIRED` pour aujourd'hui |

## 2. Scénarios authentifiés

| Scénario | Méthode | Critère PASS | Critère FAIL | État campagne |
| --- | --- | --- | --- | --- |
| JWT forgé rejeté | DAST `/auth/me` avec faux JWT | `401` | jeton forgé accepté | `PASS` sur dernière preuve `2026-02-28`, `REPLAY_REQUIRED` pour aujourd'hui |
| Réutilisation refresh token détectée | tests service auth | révocation de sessions + événement `auth_refresh_reuse_detected` | token rejoué accepté ou non journalisé | `PASS` |
| MFA admin imposée | tests service auth | login admin sans MFA refusé + événement `auth_admin_mfa_required` | login admin sans MFA accepté | `PASS` |
| Accès croisé / privilège | à rejouer via scénarios API authentifiés | `403` ou filtrage strict | accès à la donnée d'un autre compte | `PENDING` |
| Abus upload | filtre Multer + tests | `400/413` + log structuré | upload abusif non borné ou non traçable | `PASS` |
| Sessions / cookies / CSRF | middleware + tests | requêtes invalides refusées, cookies prod sécurisés | contournement accepté | `PASS` |
| OAuth callback dégradé proprement | tests/contrôleurs à compléter | erreur redirigée proprement sans fuite | crash, stack trace ou fuite de secret | `WARN` |

## 3. Critères globaux de verdict

### `PASS`

- le scénario renvoie le code attendu ;
- la défense visée est bien déclenchée ;
- aucune donnée sensible n'est divulguée ;
- si applicable, un log ou événement de preuve existe.

### `FAIL`

- le scénario contourne le contrôle ;
- un composant sensible répond sans garde-fou ;
- une fuite d'information ou un effet destructif non prévu apparaît ;
- une vulnérabilité dépendance `high` ou `critical` reste ouverte sur le périmètre rejoué.

### `WARN`

- le contrôle existe mais n'a pas pu être rejoué dans une stack active ;
- la preuve disponible est ancienne mais encore exploitable ;
- le résultat dépend d'un environnement non démarré ou non accessible.

## 4. Journal d'exécution daté

### Campagne `2026-07-12`

#### 4.1 `make network-exposure-check`

- horodatage observé : `2026-07-12T10:33:32Z`
- résultat : `PASS`
- sortie clé :
  - `allowed_public_tcp_ports=80,443`
  - `docker_public_bindings_detected=false`
  - `status=pass`

#### 4.2 `make security-audit`

- rejoué hors sandbox pour accès Docker
- résultat : `WARN`
- sortie clé :
  - `No running containers found for project gg-project.`

Interprétation :

- le script fonctionne ;
- la campagne du jour ne valide pas l'état runtime des conteneurs applicatifs, faute de stack démarrée.

#### 4.3 Audit dépendances API

- commande rejouée : `npm audit --omit=dev --json`
- résultat : `FAIL`
- synthèse :
  - `critical: 0`
  - `high: 9`
  - `moderate: 15`
  - `total: 24`

Familles principales observées :

- `mongoose`
- `multer`
- `nodemailer`
- `@nestjs/platform-express`
- `@nestjs/swagger`

#### 4.4 Audit dépendances front

- commande rejouée : `npm audit --omit=dev --json`
- résultat : `FAIL`
- synthèse :
  - `critical: 0`
  - `high: 9`
  - `moderate: 0`
  - `total: 9`

Familles principales observées :

- `@angular/common`
- `@angular/core`
- `@angular/compiler`
- `@angular/router`
- `@angular/service-worker`

#### 4.5 DAST custom

- tentative locale via `make pentest-final`
- constat :
  - `curl http://127.0.0.1:6000/weather` échoue
  - `security-audit` confirme l'absence de stack `gg-project` active
- résultat de campagne du jour : `WARN / REPLAY_REQUIRED`

Dernière preuve disponible :

- `docs/security/dast-report.json`
- générée le `2026-02-28T12:09:42.992Z`
- statut : `PASS`
- `10 / 10` tests passés

## 5. Artefacts de preuve

- `docs/security/api-audit-prod.json`
- `docs/security/front-audit-prod.json`
- `docs/security/dast-report.json`
- `docs/security/dast-report.sha256`
- `docs/security/pentest-final-report.md`
- `docs/security/pentest-final-report.sha256`

## 6. Décisions opérationnelles

1. Priorité `P1` : corriger les vulnérabilités dépendances `high` sur API et front.
2. Priorité `P1` : redémarrer une stack locale ou préprod et rejouer le DAST custom.
3. Priorité `P2` : compléter les scénarios authentifiés d'accès croisé et OAuth dégradé.
4. Priorité `P2` : relancer `security-audit` avec les conteneurs `gg-project` actifs pour obtenir un verdict runtime réel.
