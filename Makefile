COMPOSE ?= docker compose
COMPOSE_FILE ?= $(firstword $(wildcard personal-cloud-infra/docker-compose.local.yml personal-cloud-infra/docker-compose.yml docker-compose.yml))
INFRA_ENV_FILE ?= $(if $(wildcard personal-cloud-infra/.env.local),personal-cloud-infra/.env.local,personal-cloud-infra/.env)
INFRA_ENV_FILE_PROD ?= personal-cloud-infra/.env.prod
COMPOSE_FILE_PROD ?= personal-cloud-infra/docker-compose.prod.yml
DOZZLE_PORT_SCRIPT ?= scripts/docker/select_dozzle_port.sh
READ_PATH ?= README.md
READ_LINES ?= 200

ifndef COMPOSE_FILE
$(error No docker-compose file found)
endif

.PHONY: help read up up-front front-up down down-front restart restart-front logs doctor security-audit security-audit-cron docker-autoupdate-cron os-auto-updates host-hardening env-audit security-max npm-fix-perms-front npm-fix-perms-workspace clean reset recover git-sync print-api-env up-prod down-prod restart-prod logs-prod print-api-env-prod backup-create backup-restore-test pentest-final storage-redundancy-sync storage-redundancy-verify storage-redundancy-repair storage-redundancy-cron storage-disks-detect git-help git-helper

help:
	@printf "Available targets:\n"
	@printf "  make '?' (or make help)          Show this help\n"
	@printf "  make up|down|restart             Local stack lifecycle\n"
	@printf "  make up-front|down-front         Front profile lifecycle\n"
	@printf "  make up-prod|down-prod           Prod stack lifecycle\n"
	@printf "  make logs s=<service>            Follow compose logs\n"
	@printf "  make doctor                      Run diagnostics\n"
	@printf "  make security-audit              Run security audit\n"
	@printf "  make backup-create               Create backup\n"
	@printf "  make backup-restore-test         Test backup restore\n"
	@printf "  make storage-disks-detect        Detect storage disks\n"
	@printf "  make read [path=README.md] [lines=200|all]\n"
	@printf "                                   Read a file from terminal\n"
	@printf "  make git-help (or git-helper)    Show git helper commands\n"

?: help

read:
	@target_path="$(path)"; \
	if [ -z "$$target_path" ]; then target_path="$(READ_PATH)"; fi; \
	line_limit="$(lines)"; \
	if [ -z "$$line_limit" ]; then line_limit="$(READ_LINES)"; fi; \
	if [ ! -f "$$target_path" ]; then \
		echo "File not found: $$target_path"; \
		exit 1; \
	fi; \
	if [ "$$line_limit" = "all" ] || [ "$$line_limit" = "0" ]; then \
		cat "$$target_path"; \
	else \
		sed -n "1,$${line_limit}p" "$$target_path"; \
	fi

git-help:
	@printf "Git helper targets:\n"
	@printf "  make git-status\n"
	@printf "  make git-pull\n"
	@printf "  make git-sync\n"
	@printf "  make git-sync-all\n"
	@printf "  make git-dirty | git-dirty-infra | git-dirty-shared\n"
	@printf "  make git-commit-all\n"
	@printf "  make git-push-all | git-push-gg | git-push-shared\n"
	@printf "  make git-stash-list\n"
	@printf "  make git-stash-infra | git-stash-shared\n"
	@printf "  make git-stash-apply-infra | git-stash-apply-shared\n"
	@printf "  make git-unstage-infra | git-restash-infra\n"
	@printf "  make git-push-stashes\n"
	@printf "  make git-commit-push-all msg=\"your message\"\n"

git-helper: git-help

up:
	bash scripts/docker/local_up.sh

up-front:
	COMPOSE_PROFILES=front bash scripts/docker/local_up.sh

front-up: up-front

up-prod:
	INFRA_ENV_FILE=$(INFRA_ENV_FILE_PROD) bash scripts/docker/prod_up.sh

down:
	$(COMPOSE) --env-file $(INFRA_ENV_FILE) -f $(COMPOSE_FILE) down

down-front:
	COMPOSE_PROFILES=front $(COMPOSE) --env-file $(INFRA_ENV_FILE) -f $(COMPOSE_FILE) rm -f -s front down

down-prod:
	$(COMPOSE) --env-file $(INFRA_ENV_FILE_PROD) -f personal-cloud-infra/docker-compose.yml -f $(COMPOSE_FILE_PROD) down

restart: down up

restart-front: down up-front

restart-prod: down-prod up-prod

print-api-env:
	bash scripts/docker/print_effective_env.sh

print-api-env-prod:
	INFRA_ENV_FILE=$(INFRA_ENV_FILE_PROD) bash scripts/docker/print_effective_env.sh

logs:
	$(COMPOSE) --env-file $(INFRA_ENV_FILE) -f $(COMPOSE_FILE) logs -f --tail=200 $(s)

logs-prod:
	$(COMPOSE) --env-file $(INFRA_ENV_FILE_PROD) -f personal-cloud-infra/docker-compose.yml -f $(COMPOSE_FILE_PROD) logs -f --tail=200 $(s)

doctor:
	bash scripts/docker/doctor.sh

security-audit:
	bash scripts/docker/security_audit.sh

security-audit-cron:
	bash scripts/security/install_security_audit_cron.sh

docker-autoupdate-cron:
	bash scripts/security/install_docker_autoupdate_cron.sh

os-auto-updates:
	bash scripts/security/ensure_os_auto_updates.sh

host-hardening:
	bash scripts/security/setup_host_hardening.sh

env-audit:
	bash scripts/security/env_audit.sh

security-max:
	bash scripts/security/env_audit.sh
	bash scripts/docker/security_audit.sh
	bash scripts/docker/doctor.sh
	bash scripts/security/pentest_final.sh

backup-create:
	bash scripts/security/backup_create.sh

backup-restore-test:
	bash scripts/security/backup_restore_test.sh

storage-redundancy-sync:
	bash scripts/security/storage_redundancy_sync.sh

storage-redundancy-verify:
	bash scripts/security/storage_redundancy_verify.sh

storage-redundancy-repair:
	TARGET_VOLUME=$(target) SOURCE_VOLUME=$(source) bash scripts/security/storage_redundancy_repair.sh

storage-redundancy-cron:
	bash scripts/security/install_storage_redundancy_cron.sh

storage-disks-detect:
	bash scripts/security/storage_disks_detect.sh

pentest-final:
	bash scripts/security/pentest_final.sh

npm-fix-perms-front:
	bash scripts/dev/fix_npm_permissions_front.sh

npm-fix-perms-workspace:
	bash scripts/dev/fix_npm_permissions_front.sh /workspace/personal-cloud-front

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
	bash scripts/docker/mongo_fix_auth.sh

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
