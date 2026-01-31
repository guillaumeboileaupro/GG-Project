COMPOSE ?= docker compose
COMPOSE_FILE ?= $(firstword $(wildcard personal-cloud-infra/docker-compose.local.yml personal-cloud-infra/docker-compose.yml docker-compose.yml))
DOZZLE_PORT_SCRIPT ?= scripts/docker/select_dozzle_port.sh

ifndef COMPOSE_FILE
$(error No docker-compose file found)
endif

.PHONY: up down restart logs doctor clean reset recover git-sync

up:
	@DOZZLE_PORT=$$(bash $(DOZZLE_PORT_SCRIPT) 8080); \
	echo "Using DOZZLE_PORT=$$DOZZLE_PORT"; \
	DOZZLE_PORT=$$DOZZLE_PORT $(COMPOSE) -f $(COMPOSE_FILE) up -d --build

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

# ---- Git helpers ----

SUBMODULES := personal-cloud-api personal-cloud-front personal-cloud-infra personal-cloud-shared

.PHONY: git-status git-sync git-pull git-commit-all git-push-all

git-status:
	@git status
	@git submodule status

git-pull:
	@git pull --ff-only
	@git submodule sync -- $(SUBMODULES)
	@git submodule update --init $(SUBMODULES)
	@set -e; for sm in $(SUBMODULES); do \
		cd $$sm; \
		git fetch --all --prune; \
		cd - >/dev/null; \
	done

git-sync:
	@set -e; for sm in $(SUBMODULES); do \
		cd $$sm; \
		git diff --quiet && git diff --cached --quiet || { echo "$$sm dirty"; exit 1; }; \
		git fetch origin --prune; \
		(git show-ref --verify --quiet refs/remotes/origin/main && git switch -C main origin/main) || \
		(git show-ref --verify --quiet refs/remotes/origin/master && git switch -C master origin/master) || \
		{ echo "$$sm: no origin/main or origin/master"; exit 1; }; \
		cd - >/dev/null; \
	done
	@$(MAKE) git-status

git-commit-all:
	@set -e; \
	read -r -p "commit message: " msg; \
	[ -n "$$msg" ] || { echo "empty message"; exit 1; }; \
	for sm in $(SUBMODULES); do \
		echo "===== $$sm ====="; \
		cd $$sm; \
		git status --porcelain | grep -q . || { echo "clean"; cd - >/dev/null; continue; }; \
		git add -A; \
		git commit -m "$$msg"; \
		cd - >/dev/null; \
	done

git-push-all:
	@set -e; for sm in $(SUBMODULES); do \
		echo "===== $$sm ====="; \
		cd $$sm; \
		git status --porcelain | grep -q . && { echo "DIRTY: $$sm"; exit 1; } || true; \
		git push; \
		cd - >/dev/null; \
	done; \
	git status --porcelain | grep -q . && { echo "DIRTY: GG-Project"; exit 1; } || true; \
	git push origin main

.PHONY: git-push-gg

git-push-gg:
	@set -e; \
	git status --porcelain | grep -q . || { echo "clean"; exit 0; }; \
	git add Makefile scripts/docker/select_dozzle_port.sh $(SUBMODULES); \
	git commit -m "Update tooling + submodule pointers"; \
	git push origin main; \
	git status
