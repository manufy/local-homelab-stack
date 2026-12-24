# local-homelab-stack
#
# Thin wrapper around `docker compose` for the four stacks.
# Order matters: dns -> pki -> ops -> ntfy.

SHELL   := /bin/sh
STACKS  := dns pki ops ntfy
COMPOSE := docker compose
NETWORK := ops-stack_default
MD_FILES := README.md README.es.md CHANGELOG.md CONTRIBUTING.md SECURITY.md \
            CREDITS.md docs/*.md stacks/*/README.md scripts/README.md \
            contrib/README.md
SHELLCHECK := $(shell command -v shellcheck 2>/dev/null || echo .venv/bin/shellcheck)
PROFILE :=

.DEFAULT_GOAL := help

.PHONY: help bootstrap init network doctor fork-check dirs config lint up up-ai down ps logs backup unseal renew restore-test

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS = ":.*?## "} {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

bootstrap: ## Create .env from .env.example in each stack (never overwrites)
	@for s in $(STACKS); do \
	  if [ -f stacks/$$s/.env ]; then \
	    echo "keep   stacks/$$s/.env"; \
	  else \
	    cp stacks/$$s/.env.example stacks/$$s/.env; \
	    echo "create stacks/$$s/.env"; \
	  fi; \
	done

init: ## Create the .env files and generate secrets (DOMAIN=... optional)
	@python3 scripts/init-env.py $(if $(DOMAIN),--domain "$(DOMAIN)")

network: ## Create the shared external network if it does not exist
	@docker network inspect $(NETWORK) >/dev/null 2>&1 \
	  || { docker network create $(NETWORK) && echo "created $(NETWORK)"; }

doctor: ## Check docker, ports, .env, CA, network and DNS before starting
	@scripts/doctor.sh

dirs: ## Create the dockerdata directories (fixes ownership on Linux)
	@scripts/prepare-dirs.sh

fork-check: ## Report placeholders left after adapting the template
	@scripts/fork-check.sh

config: ## Validate every compose file (needs .env)
	@for s in $(STACKS); do \
	  [ -f stacks/$$s/.env ] || { echo "missing stacks/$$s/.env: run 'make init'"; exit 1; }; \
	  printf '== %s\n' $$s; \
	  $(COMPOSE) -f stacks/$$s/compose.yaml config -q || exit 1; \
	done

lint: ## shellcheck the scripts and markdownlint the docs (if installed)
	@if [ -x "$(SHELLCHECK)" ]; then \
	  "$(SHELLCHECK)" scripts/*.sh; \
	else \
	  echo "shellcheck not installed, skipping"; \
	fi
	@if command -v markdownlint-cli2 >/dev/null 2>&1; then \
	  markdownlint-cli2 $(MD_FILES); \
	elif command -v markdownlint >/dev/null 2>&1; then \
	  markdownlint $(MD_FILES); \
	else \
	  echo "markdownlint not installed, skipping"; \
	fi

# First run: follow "Getting started" in README.md. OpenBao must issue the
# root CA (stacks/pki/ca-site/CA.pem) before pki and ops can start.
up: network dirs ## Start every stack in order (dns, pki, ops, ntfy)
	@for s in $(STACKS); do \
	  case $$s in pki|ops) \
	    [ -f stacks/pki/ca-site/CA.pem ] || { echo "stacks/pki/ca-site/CA.pem is missing: export the root CA first (docs/operations.md)"; exit 1; } \
	  ;; esac; \
	  printf '== %s\n' $$s; \
	  $(COMPOSE) $(PROFILE) -f stacks/$$s/compose.yaml up -d || exit 1; \
	done

up-ai: PROFILE := --profile ai
up-ai: up ## Start everything, including the optional "ai" profile

down: PROFILE := --profile ai
down: ## Stop every stack (keeps data)
	@for s in $(STACKS); do \
	  printf '== %s\n' $$s; \
	  $(COMPOSE) $(PROFILE) -f stacks/$$s/compose.yaml down || exit 1; \
	done

ps: PROFILE := --profile ai
ps: ## Show the containers of every stack
	@for s in $(STACKS); do \
	  printf '== %s\n' $$s; \
	  $(COMPOSE) $(PROFILE) -f stacks/$$s/compose.yaml ps; \
	done

logs: PROFILE := --profile ai
logs: ## Follow one stack's logs: make logs S=dns
	@[ -n "$(S)" ] || { echo "usage: make logs S=<dns|pki|ops|ntfy>"; exit 1; }
	$(COMPOSE) $(PROFILE) -f stacks/$(S)/compose.yaml logs -f --tail=100

backup: ## Run every backup script
	@for f in scripts/*-backup.sh; do \
	  printf '== %s\n' $$f; \
	  "$$f" || exit 1; \
	done

restore-test: ## Verify the latest backup of each service
	@scripts/restore-test.sh

unseal: ## Unseal OpenBao after a restart
	@scripts/pki-unseal.sh

renew: ## Renew the wildcard and upload it to NPMplus
	@python3 scripts/pki-npm-sync.py
