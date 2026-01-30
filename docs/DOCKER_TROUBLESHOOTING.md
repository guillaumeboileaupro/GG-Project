# Docker Troubleshooting

## Commandes rapides

- `make up` : build + start
- `make down` : stop
- `make restart` : down + up
- `make logs s=api` : logs service
- `make doctor` : diagnostic
- `make recover` : reparations guidees
- `make clean` : nettoyage safe
- `make reset` : reset destructif (volumes)

## Docker Doctor

Le doctor verifie:
- docker/daemon/compose
- conflits de ports
- etat des services (running/health)
- logs d'erreurs courantes
- ressources disque/memoire

Exit code:
- 0: OK/WARN
- 2: FAIL (bloquant)

## Problemes frequents

### Ports occupes
Symptomes: `EADDRINUSE`, `address already in use`

Actions:
- liberer le port (`ss -ltnp`)
- ou changer le port dans `.env`

### Mongo locked / WiredTiger
Symptomes: `data directory is locked`, `WiredTiger`

Actions:
- `make recover` (propose suppression du lock)
- reset DB: `make reset` (destructif)

### Permission denied / EACCES
Symptomes: `EACCES`, `Permission denied`

Actions:
- `make recover` (propose chown du volume)

### ENOSPC (disk full)
Symptomes: `ENOSPC`, `no space left on device`

Actions:
- `make clean`
- `scripts/docker/clean.sh --all --yes`

### DNS issues / getaddrinfo
Actions:
- redemarrer Docker daemon
- configurer DNS dans `/etc/docker/daemon.json` (manuel)

## Reset DB vs Reset All

- Reset DB: supprime uniquement le volume Mongo (perte des donnees)
- Reset All: supprime tous les volumes du projet (perte totale)

Utiliser `make reset` uniquement si tu acceptes la perte de donnees.
