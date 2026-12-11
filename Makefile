COMPOSE := docker compose
# Creates .env from .env.example on first use
-include .env
CLOUDBEAVER_PORT ?= 8978
MYSQL_PORT ?= 3306
DATASETS ?= course,sakila,world,chinook
JUPYTER_PORT ?= 8888
# Jupyter runs as your user so notebooks it saves aren't owned by root
export HOST_UID := $(shell id -u)
export HOST_GID := $(shell id -g)
# `down` and `reset-all` must also reach the optional services
ALL_PROFILES := --profile '*'
# $(call mysql_cli,<extra flags>) - mysql client inside the container, using its root password
mysql_cli = sh -c 'MYSQL_PWD="$$MYSQL_ROOT_PASSWORD" exec mysql -uroot $(1) $(db)'

.DEFAULT_GOAL := help
.PHONY: help up down restart ps logs shell run datasets fetch load check solution jupyter datagen reset reset-all

help: ## Show this help
	@grep -hE '^[a-zA-Z_-]+:.*?## ' Makefile | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'

.env:
	cp .env.example .env

up: .env fetch ## Start MySQL and CloudBeaver, wait until healthy
	$(COMPOSE) up -d --wait
	@echo
	@echo "  CloudBeaver: http://localhost:$(CLOUDBEAVER_PORT)  (login from .env)"
	@echo "  MySQL:       localhost:$(MYSQL_PORT)  user root"

down: ## Stop everything, including Jupyter (data is kept)
	$(COMPOSE) $(ALL_PROFILES) down

restart: down up ## Restart everything

ps: ## Show container status
	$(COMPOSE) ps

logs: ## Follow logs (make logs s=mysql for one service)
	$(COMPOSE) logs -f $(s)

shell: ## Open a mysql client shell (make shell db=sql_store)
	$(COMPOSE) exec mysql $(call mysql_cli)

run: ## Run a .sql file (make run f=path/to/file.sql db=sql_store)
	@test -n "$(f)" || (echo "usage: make run f=file.sql [db=name]"; exit 1)
	$(COMPOSE) exec -T mysql $(call mysql_cli,--table) < $(f)

datasets: ## List datasets (* = downloaded or bundled)
	@for d in datasets/*/; do n=$$(basename $$d); \
	  if [ ! -f $$d/fetch.sh ] || [ -f $$d/data/.done ]; then m='*'; else m=' '; fi; \
	  case ",$(DATASETS)," in *",$$n,"*) on='loaded on reset';; *) on='';; esac; \
	  printf "  %s %-10s %s\n" "$$m" "$$n" "$$on"; done

fetch: ## Download the datasets in DATASETS (or: make fetch d=employees)
	@./datasets/fetch.sh $(or $(d),$(DATASETS))

load: ## Load a dataset into the running MySQL (make load d=employees)
	@test -n "$(d)" || (echo "usage: make load d=<dataset>  (see: make datasets)"; exit 1)
	@./datasets/fetch.sh $(d)
	$(COMPOSE) exec -T mysql bash /datasets/load.sh $(d)

check: ## Check exercise answers (make check, or x=01-basics, or x=01-basics/03)
	@$(COMPOSE) exec -T mysql bash /exercises/check.sh $(x)

solution: ## Show an exercise's reference solution (make solution x=01-basics/03)
	@test -n "$(x)" || (echo "usage: make solution x=01-basics/03"; exit 1)
	@ls exercises/solutions/$(x)*.sql >/dev/null 2>&1 || (echo "no exercise matches '$(x)'"; exit 1)
	@for f in exercises/solutions/$(x)*.sql; do echo "-- $$f"; cat $$f; echo; done

jupyter: .env ## Start JupyterLab with SQL notebooks (http://localhost:8888)
	$(COMPOSE) --profile jupyter up -d --wait --build jupyter
	@echo
	@echo "  JupyterLab: http://localhost:$(JUPYTER_PORT)  (notebooks/ folder)"

datagen: ## Generate a fake shop database (make datagen customers=50000 orders=500000 db=shop_big)
	$(COMPOSE) --profile tools run --rm --build datagen \
	  $(if $(db),--db $(db)) $(if $(customers),--customers $(customers)) \
	  $(if $(products),--products $(products)) $(if $(orders),--orders $(orders)) \
	  $(if $(seed),--seed $(seed))

reset: ## Wipe MySQL data and reload DATASETS (keeps CloudBeaver)
	$(COMPOSE) rm -sf mysql
	docker volume rm -f mysql_playground_mysql-data
	$(MAKE) up

reset-all: ## Wipe ALL data, including CloudBeaver scripts and settings
	$(COMPOSE) $(ALL_PROFILES) down -v
	$(MAKE) up
