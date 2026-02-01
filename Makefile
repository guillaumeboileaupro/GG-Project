COMPOSE ?= docker compose
COMPOSE_FILE ?= $(firstword $(wildcard personal-cloud-infra/docker-compose.local.yml personal-cloud-infra/docker-compose.yml docker-compose.yml))
DOZZLE_PORT_SCRIPT ?= scripts/docker/select_dozzle_port.sh

ifndef COMPOSE_FILE
$(error No docker-compose file found)
endif

.PHONY: up down restart logs doctor clean reset recover git-sync

up:
	bash scripts/docker/local_up.sh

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

.PHONY: mongo-fix-auth mongo-fix

mongo-fix:
	bash scripts/docker/mongo_fix_auth.sh

mongo-fix-auth:
	@if [ -z "$$NEW_MONGO_PASSWORD" ]; then echo "ERROR: set NEW_MONGO_PASSWORD=..."; exit 1; fi
	@bash scripts/docker/pc-fix-mongo-auth.sh


# ---- Git helpers ----

SUBMODULES := personal-cloud-api personal-cloud-front personal-cloud-infra personal-cloud-shared

.PHONY: git-status git-pull git-sync git-commit-all git-push-all git-push-gg git-dirty git-dirty-infra git-dirty-shared git-sync-all git-stash-list

git-dirty:
	@bash scripts/git/dirty.sh

git-sync-all:
	@bash scripts/git/stash-dirty.sh
	@bash scripts/git/sync.sh

git-status:
	@bash scripts/git/status.sh

git-pull:
	@bash scripts/git/pull.sh

git-sync:
	@bash scripts/git/sync.sh

git-commit-all:
	@bash scripts/git/commit-all.sh

git-push-all:
	@bash scripts/git/push-all.sh

git-push-gg:
	@bash scripts/git/push-gg.sh

git-dirty-infra:
	@bash -lc 'cd personal-cloud-infra && git status --porcelain'

git-dirty-shared:
	@bash -lc 'cd personal-cloud-shared && git status --porcelain'

git-stash-list:
	@bash scripts/git/stash-list.sh

git-stash-apply-infra:
	@bash scripts/git/stash-apply-infra.sh

git-stash-apply-shared:
	@bash scripts/git/stash-apply-shared.sh

git-unstage-infra:
	@bash scripts/git/unstage-infra.sh
	
git-stash-infra:
	@bash scripts/git/stash-infra.sh
	
git-stash-shared:
	@bash scripts/git/stash-shared.sh

git-push-shared:
	@bash scripts/git/push-shared-from-stash.sh "$(msg)"

git-push-stashes:
	@bash scripts/git/push-stashes.sh

git-restash-infra:
	@bash scripts/git/restash-infra.sh
	
git-commit-push-all:
	@bash scripts/git/commit-push-all.sh "$(msg)"