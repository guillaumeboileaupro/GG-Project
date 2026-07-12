COMPOSE ?= docker compose
COMPOSE_FILE ?= $(firstword $(wildcard personal-cloud-infra/docker-compose.local.yml personal-cloud-infra/docker-compose.yml docker-compose.yml))
INFRA_ENV_FILE ?= $(if $(wildcard personal-cloud-infra/.env.local),personal-cloud-infra/.env.local,personal-cloud-infra/.env)
INFRA_ENV_FILE_PROD ?= personal-cloud-infra/.env.prod
COMPOSE_FILE_PROD ?= personal-cloud-infra/docker-compose.prod.yml
DOZZLE_PORT_SCRIPT ?= scripts/docker/select_dozzle_port.sh
READ_PATH ?= README.md
READ_LINES ?= 200
MAKE_LOG_DIR ?= .make-logs
MAKE_LOG_FILE ?= $(MAKE_LOG_DIR)/history.jsonl
MAKE_LOG_MIRROR_FILE ?= scripts/make/logs/history.jsonl
MAKE_LOG_UI_PORT ?= 8787
MAKE_LOG_UI_HOST ?= 127.0.0.1
MAKE_LOGGER ?= scripts/make/run_logged_target.sh
MAKE_LOG_UI_SCRIPT ?= scripts/make/logs_ui.mjs
MAKE_READ_SCRIPT ?= scripts/make/read_file.sh
MAKE_HELP_SCRIPT ?= scripts/make/show_help.sh
MAKE_GIT_HELP_SCRIPT ?= scripts/make/show_git_help.sh
MAKE_SHOW_LOGS_SCRIPT ?= scripts/make/show_logs.sh
MAKE_CLEAR_LOGS_SCRIPT ?= scripts/make/clear_logs.sh
PWA_LOCAL_UP_SCRIPT ?= scripts/docker/pwa_local_up.sh
PWA_LOCAL_DOWN_SCRIPT ?= scripts/docker/pwa_local_down.sh
ENV_SHARE_SCRIPT ?= scripts/security/env_share.sh

define run_logged
	@MAKE_LOG_FILE="$(MAKE_LOG_FILE)" MAKE_LOG_DIR="$(MAKE_LOG_DIR)" MAKE_LOG_MIRROR_FILE="$(MAKE_LOG_MIRROR_FILE)" MAKECMDGOALS="$(MAKECMDGOALS)" bash $(MAKE_LOGGER) "$@" -- $(1)
endef

ifndef COMPOSE_FILE
$(error No docker-compose file found)
endif

.PHONY: help read make-logs make-logs-ui make-logs-clear up up-front front-up open-local-app install-local-launcher pwa-local pwa-local-down pwa-prod down down-front restart restart-front logs doctor type-audit type-audit-strict type-audit-report type-audit-ci type-audit-ci-strict security-audit security-audit-cron docker-autoupdate-cron os-auto-updates host-hardening env-audit env-share-pack env-share-unpack env-share-verify domain-dns-check domain-dns-check-cron network-exposure-check security-max runtime-secrets-rotate npm-fix-perms-front npm-fix-perms-workspace clean reset recover git-sync print-api-env up-prod down-prod restart-prod logs-prod print-api-env-prod backup-create backup-restore-test backup-restore-volume-test pentest-final storage-redundancy-sync storage-redundancy-verify storage-redundancy-repair storage-redundancy-cron storage-disks-detect password-manager-up password-manager-down password-manager-logs password-manager-up-prod password-manager-down-prod password-manager-logs-prod password-manager-backup-key-init password-manager-backup-encrypted password-manager-backup-cron password-manager-restore-test password-manager-restore-cron password-manager-monitor password-manager-monitor-cron password-manager-policy-audit password-manager-fail2ban password-manager-rotate-secrets password-manager-admin-review password-manager-admin-review-cron password-manager-hardening admin-console-up admin-console-down admin-console-logs admin-console-up-prod admin-console-down-prod admin-console-logs-prod admin-console-review admin-console-review-cron git-help git-helper

help:
	$(call run_logged,bash $(MAKE_HELP_SCRIPT))

?: help

read:
	$(call run_logged,bash $(MAKE_READ_SCRIPT) "$(if $(path),$(path),$(READ_PATH))" "$(if $(lines),$(lines),$(READ_LINES))")

git-help:
	$(call run_logged,bash $(MAKE_GIT_HELP_SCRIPT))

git-helper: git-help

make-logs:
	@bash $(MAKE_SHOW_LOGS_SCRIPT) "$(MAKE_LOG_FILE)" "$(n)"

make-logs-ui:
	@MAKE_LOG_FILE="$(MAKE_LOG_FILE)" node $(MAKE_LOG_UI_SCRIPT) "$(MAKE_LOG_FILE)" "$(MAKE_LOG_UI_HOST)" "$(MAKE_LOG_UI_PORT)"

make-logs-clear:
	@bash $(MAKE_CLEAR_LOGS_SCRIPT) "$(MAKE_LOG_FILE)" "$(MAKE_LOG_MIRROR_FILE)"

up:
	$(call run_logged,bash scripts/docker/local_up.sh)

up-front:
	$(call run_logged,env COMPOSE_PROFILES=front bash scripts/docker/local_up.sh)

front-up: up-front

open-local-app:
	$(call run_logged,bash scripts/desktop/open_local_app.sh)

install-local-launcher:
	$(call run_logged,bash scripts/desktop/install_linux_launcher.sh)

pwa-local:
	$(call run_logged,bash $(PWA_LOCAL_UP_SCRIPT))

pwa-local-down:
	$(call run_logged,bash $(PWA_LOCAL_DOWN_SCRIPT))

pwa-prod: up-prod

up-prod:
	$(call run_logged,env INFRA_ENV_FILE=$(INFRA_ENV_FILE_PROD) bash scripts/docker/prod_up.sh)

down:
	$(call run_logged,bash scripts/docker/local_down.sh)

down-front:
	$(call run_logged,env COMPOSE_PROFILES=front $(COMPOSE) --env-file $(INFRA_ENV_FILE) -f $(COMPOSE_FILE) rm -f -s front down)

down-prod:
	$(call run_logged,env COMPOSE_PROFILES=mail,ops,vault $(COMPOSE) --env-file $(INFRA_ENV_FILE_PROD) -f personal-cloud-infra/docker-compose.yml -f $(COMPOSE_FILE_PROD) down)

restart: down up

restart-front: down up-front

restart-prod: down-prod up-prod

print-api-env:
	$(call run_logged,bash scripts/docker/print_effective_env.sh)

print-api-env-prod:
	$(call run_logged,env INFRA_ENV_FILE=$(INFRA_ENV_FILE_PROD) bash scripts/docker/print_effective_env.sh)

logs:
	$(call run_logged,$(COMPOSE) --env-file $(INFRA_ENV_FILE) -f $(COMPOSE_FILE) logs -f --tail=200 $(s))

password-manager-up:
	$(call run_logged,bash -lc 'PROJECT="$$(grep -E "^COMPOSE_PROJECT_NAME=" "$(INFRA_ENV_FILE)" 2>/dev/null | tail -n1 | cut -d= -f2- | tr -d "\"'"'"'" || true)"; PROJECT="$${PROJECT:-gg-project}"; docker network inspect "$${PROJECT}_vault" >/dev/null 2>&1 || docker network create "$${PROJECT}_vault" >/dev/null; docker volume inspect "$${PROJECT}_vaultwarden_data" >/dev/null 2>&1 || docker volume create "$${PROJECT}_vaultwarden_data" >/dev/null; $(COMPOSE) --env-file "$(INFRA_ENV_FILE)" -f "$(COMPOSE_FILE)" up -d vaultwarden')

password-manager-down:
	$(call run_logged,$(COMPOSE) --env-file $(INFRA_ENV_FILE) -f $(COMPOSE_FILE) stop vaultwarden)

password-manager-logs:
	$(call run_logged,$(COMPOSE) --env-file $(INFRA_ENV_FILE) -f $(COMPOSE_FILE) logs -f --tail=200 vaultwarden)

logs-prod:
	$(call run_logged,env COMPOSE_PROFILES=mail,ops,vault $(COMPOSE) --env-file $(INFRA_ENV_FILE_PROD) -f personal-cloud-infra/docker-compose.yml -f $(COMPOSE_FILE_PROD) logs -f --tail=200 $(s))

password-manager-up-prod:
	$(call run_logged,bash -lc 'PROJECT="$$(grep -E "^COMPOSE_PROJECT_NAME=" "$(INFRA_ENV_FILE_PROD)" 2>/dev/null | tail -n1 | cut -d= -f2- | tr -d "\"'"'"'" || true)"; PROJECT="$${PROJECT:-gg-project}"; docker network inspect "$${PROJECT}_vault" >/dev/null 2>&1 || docker network create "$${PROJECT}_vault" >/dev/null; docker volume inspect "$${PROJECT}_vaultwarden_data" >/dev/null 2>&1 || docker volume create "$${PROJECT}_vaultwarden_data" >/dev/null; COMPOSE_PROFILES=vault $(COMPOSE) --env-file "$(INFRA_ENV_FILE_PROD)" -f personal-cloud-infra/docker-compose.yml -f "$(COMPOSE_FILE_PROD)" up -d vaultwarden')

password-manager-down-prod:
	$(call run_logged,env COMPOSE_PROFILES=vault $(COMPOSE) --env-file $(INFRA_ENV_FILE_PROD) -f personal-cloud-infra/docker-compose.yml -f $(COMPOSE_FILE_PROD) stop vaultwarden)

password-manager-logs-prod:
	$(call run_logged,env COMPOSE_PROFILES=vault $(COMPOSE) --env-file $(INFRA_ENV_FILE_PROD) -f personal-cloud-infra/docker-compose.yml -f $(COMPOSE_FILE_PROD) logs -f --tail=200 vaultwarden)

password-manager-backup-key-init:
	$(call run_logged,bash scripts/security/password_manager_init_backup_key.sh)

password-manager-backup-encrypted:
	$(call run_logged,bash scripts/security/password_manager_backup_encrypted.sh)

password-manager-backup-cron:
	$(call run_logged,bash scripts/security/install_password_manager_backup_cron.sh)

password-manager-restore-test:
	$(call run_logged,bash scripts/security/password_manager_restore_test.sh)

password-manager-restore-cron:
	$(call run_logged,bash scripts/security/install_password_manager_restore_cron.sh)

password-manager-monitor:
	$(call run_logged,bash scripts/security/password_manager_monitor.sh)

password-manager-monitor-cron:
	$(call run_logged,bash scripts/security/install_password_manager_monitoring_cron.sh)

password-manager-policy-audit:
	$(call run_logged,bash scripts/security/password_manager_policy_audit.sh)

password-manager-fail2ban:
	$(call run_logged,bash scripts/security/setup_fail2ban_vaultwarden.sh)

password-manager-rotate-secrets:
	$(call run_logged,bash scripts/security/password_manager_rotate_tech_secrets.sh)

password-manager-admin-review:
	$(call run_logged,bash scripts/security/password_manager_admin_review.sh)

password-manager-admin-review-cron:
	$(call run_logged,bash scripts/security/install_password_manager_admin_review_cron.sh)

password-manager-hardening:
	$(call run_logged,bash scripts/security/password_manager_policy_audit.sh)
	$(call run_logged,bash scripts/security/password_manager_monitor.sh)

admin-console-up:
	$(call run_logged,env COMPOSE_PROFILES=admin-console COMPOSE_SERVICES=admin-console bash scripts/docker/local_up.sh)

admin-console-down:
	$(call run_logged,env COMPOSE_PROFILES=admin-console $(COMPOSE) --env-file $(INFRA_ENV_FILE) -f $(COMPOSE_FILE) stop admin-console)

admin-console-logs:
	$(call run_logged,env COMPOSE_PROFILES=admin-console $(COMPOSE) --env-file $(INFRA_ENV_FILE) -f $(COMPOSE_FILE) logs -f --tail=200 admin-console)

admin-console-up-prod:
	$(call run_logged,bash -lc 'PROJECT="$$(grep -E "^COMPOSE_PROJECT_NAME=" "$(INFRA_ENV_FILE_PROD)" 2>/dev/null | tail -n1 | cut -d= -f2- | tr -d "\"'"'"'" || true)"; PROJECT="$${PROJECT:-gg-project}"; for network in "$${PROJECT}_traefik" "$${PROJECT}_admin_console"; do docker network inspect "$${network}" >/dev/null 2>&1 || docker network create "$${network}" >/dev/null; done; docker volume inspect "$${PROJECT}_admin_console_logs" >/dev/null 2>&1 || docker volume create "$${PROJECT}_admin_console_logs" >/dev/null; COMPOSE_PROFILES=admin-console $(COMPOSE) --env-file "$(INFRA_ENV_FILE_PROD)" -f personal-cloud-infra/docker-compose.yml -f "$(COMPOSE_FILE_PROD)" up -d traefik admin-console')

admin-console-down-prod:
	$(call run_logged,env COMPOSE_PROFILES=admin-console $(COMPOSE) --env-file $(INFRA_ENV_FILE_PROD) -f personal-cloud-infra/docker-compose.yml -f $(COMPOSE_FILE_PROD) stop admin-console)

admin-console-logs-prod:
	$(call run_logged,env COMPOSE_PROFILES=admin-console $(COMPOSE) --env-file $(INFRA_ENV_FILE_PROD) -f personal-cloud-infra/docker-compose.yml -f $(COMPOSE_FILE_PROD) logs -f --tail=200 admin-console)

admin-console-review:
	$(call run_logged,bash scripts/security/admin_console_review.sh)

admin-console-review-cron:
	$(call run_logged,bash scripts/security/install_admin_console_review_cron.sh)

doctor:
	$(call run_logged,bash scripts/docker/doctor.sh)

type-audit:
	$(call run_logged,env TYPE_AUDIT_EXIT_ON_FINDINGS=0 bash scripts/dev/code_type_audit.sh)

type-audit-strict:
	$(call run_logged,env TYPE_AUDIT_STRICT_AS=1 TYPE_AUDIT_EXIT_ON_FINDINGS=0 bash scripts/dev/code_type_audit.sh)

type-audit-report:
	$(call run_logged,env TYPE_AUDIT_STRICT_AS=$(if $(strict),1,0) TYPE_AUDIT_REPORT_ONLY=1 bash scripts/dev/code_type_audit.sh)

type-audit-ci:
	$(call run_logged,env TYPE_AUDIT_EXIT_ON_FINDINGS=1 bash scripts/dev/code_type_audit.sh)

type-audit-ci-strict:
	$(call run_logged,env TYPE_AUDIT_STRICT_AS=1 TYPE_AUDIT_EXIT_ON_FINDINGS=0 bash scripts/dev/code_type_audit.sh)

security-audit:
	$(call run_logged,bash scripts/docker/security_audit.sh)

security-audit-cron:
	$(call run_logged,bash scripts/security/install_security_audit_cron.sh)

docker-autoupdate-cron:
	$(call run_logged,bash scripts/security/install_docker_autoupdate_cron.sh)

os-auto-updates:
	$(call run_logged,bash scripts/security/ensure_os_auto_updates.sh)

host-hardening:
	$(call run_logged,bash scripts/security/setup_host_hardening.sh)

env-audit:
	$(call run_logged,bash scripts/security/env_audit.sh)

env-share-pack:
	$(call run_logged,bash $(ENV_SHARE_SCRIPT) pack)

env-share-unpack:
	$(call run_logged,bash $(ENV_SHARE_SCRIPT) unpack)

env-share-verify:
	$(call run_logged,bash $(ENV_SHARE_SCRIPT) verify)

domain-dns-check:
	$(call run_logged,bash scripts/security/domain_dns_check.sh)

domain-dns-check-cron:
	$(call run_logged,bash scripts/security/install_domain_dns_check_cron.sh)

network-exposure-check:
	$(call run_logged,bash scripts/security/network_exposure_check.sh)

security-max:
	$(call run_logged,bash scripts/security/env_audit.sh)
	$(call run_logged,bash scripts/docker/security_audit.sh)
	$(call run_logged,bash scripts/docker/doctor.sh)
	$(call run_logged,bash scripts/security/domain_dns_check.sh)
	$(call run_logged,bash scripts/security/network_exposure_check.sh)
	$(call run_logged,bash scripts/security/pentest_final.sh)

runtime-secrets-rotate:
	$(call run_logged,bash scripts/security/rotate_runtime_secrets.sh)

backup-create:
	$(call run_logged,bash scripts/security/backup_create.sh)

backup-restore-test:
	$(call run_logged,bash scripts/security/backup_restore_test.sh)

backup-restore-volume-test:
	$(call run_logged,bash scripts/security/backup_restore_volume_test.sh)

storage-redundancy-sync:
	$(call run_logged,bash scripts/security/storage_redundancy_sync.sh)

storage-redundancy-verify:
	$(call run_logged,bash scripts/security/storage_redundancy_verify.sh)

storage-redundancy-repair:
	$(call run_logged,env TARGET_VOLUME=$(target) SOURCE_VOLUME=$(source) bash scripts/security/storage_redundancy_repair.sh)

storage-redundancy-cron:
	$(call run_logged,bash scripts/security/install_storage_redundancy_cron.sh)

storage-disks-detect:
	$(call run_logged,bash scripts/security/storage_disks_detect.sh)

pentest-final:
	$(call run_logged,bash scripts/security/pentest_final.sh)

npm-fix-perms-front:
	$(call run_logged,bash scripts/dev/fix_npm_permissions_front.sh)

npm-fix-perms-workspace:
	$(call run_logged,bash scripts/dev/fix_npm_permissions_front.sh /workspace/personal-cloud-front)

clean:
	$(call run_logged,bash scripts/docker/clean.sh --project-only)

recover:
	$(call run_logged,bash scripts/docker/recover.sh)

reset:
	$(call run_logged,bash scripts/docker/recover.sh --reset-all --yes)

.PHONY: mongo-fix-auth mongo-fix

mongo-fix:
	$(call run_logged,bash scripts/docker/mongo_fix_auth.sh)

mongo-fix-auth:
	$(call run_logged,bash scripts/docker/mongo_fix_auth.sh)

# ---- Git helpers ----

SUBMODULES := personal-cloud-api personal-cloud-front personal-cloud-infra personal-cloud-shared

.PHONY: git-status git-pull git-sync git-commit-all git-push-all git-push-gg git-dirty git-dirty-infra git-dirty-shared git-sync-all git-stash-list git-install-hooks

git-dirty:
	$(call run_logged,bash scripts/git/dirty.sh)

git-sync-all:
	$(call run_logged,bash scripts/git/stash-dirty.sh)
	$(call run_logged,bash scripts/git/sync.sh)

git-status:
	$(call run_logged,bash scripts/git/status.sh)

git-pull:
	$(call run_logged,bash scripts/git/pull.sh)

git-sync:
	$(call run_logged,bash scripts/git/sync.sh)

git-install-hooks:
	$(call run_logged,bash scripts/git/install-hooks.sh)

git-commit-all:
	$(call run_logged,bash scripts/git/commit-all.sh)

git-push-all:
	$(call run_logged,bash scripts/git/push-all.sh)

git-push-gg:
	$(call run_logged,bash scripts/git/push-gg.sh)

git-dirty-infra:
	$(call run_logged,bash -lc "cd personal-cloud-infra && git status --porcelain")

git-dirty-shared:
	$(call run_logged,bash -lc "cd personal-cloud-shared && git status --porcelain")

git-stash-list:
	$(call run_logged,bash scripts/git/stash-list.sh)

git-stash-apply-infra:
	$(call run_logged,bash scripts/git/stash-apply-infra.sh)

git-stash-apply-shared:
	$(call run_logged,bash scripts/git/stash-apply-shared.sh)

git-unstage-infra:
	$(call run_logged,bash scripts/git/unstage-infra.sh)
	
git-stash-infra:
	$(call run_logged,bash scripts/git/stash-infra.sh)
	
git-stash-shared:
	$(call run_logged,bash scripts/git/stash-shared.sh)

git-push-shared:
	$(call run_logged,bash scripts/git/push-shared-from-stash.sh "$(msg)")

git-push-stashes:
	$(call run_logged,bash scripts/git/push-stashes.sh)

git-restash-infra:
	$(call run_logged,bash scripts/git/restash-infra.sh)

git-commit-push-all:
	$(call run_logged,bash scripts/git/commit-push-all.sh "$(msg)")
