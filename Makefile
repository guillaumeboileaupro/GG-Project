COMPOSE ?= docker compose
COMPOSE_FILE ?= $(firstword $(wildcard personal-cloud-infra/docker-compose.local.yml personal-cloud-infra/docker-compose.yml docker-compose.yml))

ifndef COMPOSE_FILE
$(error No docker-compose file found)
endif

.PHONY: up down restart logs doctor clean reset recover git-sync

up:
	$(COMPOSE) -f $(COMPOSE_FILE) up -d --build

down:
	$(COMPOSE) -f $(COMPOSE_FILE) down

restart: down up

logs:
	$(COMPOSE) -f $(COMPOSE_FILE) logs -f --tail=200 $(s)

doctor:
	bash scripts/docker/doctor.sh

clean:
	bash scripts/docker/clean.sh --project-only

recover:
	bash scripts/docker/recover.sh

reset:
	bash scripts/docker/recover.sh --reset-all --yes

git-sync:
	bash scripts/git-sync.sh "$(msg)" 
