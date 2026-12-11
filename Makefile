COMPOSE := docker compose
# Creates .env from .env.example on first use
-include .env
CLOUDBEAVER_PORT ?= 8978
MYSQL_PORT ?= 3306
DATASETS ?= course,sakila,world,chinook
# $(call mysql_cli,<extra flags>) - mysql client inside the container, using its root password
mysql_cli = sh -c 'MYSQL_PWD="$$MYSQL_ROOT_PASSWORD" exec mysql -uroot $(1) $(db)'

.DEFAULT_GOAL := help
.PHONY: help up down restart ps logs shell run datasets fetch load reset reset-all

help: ## Show this help
	@grep -hE '^[a-zA-Z_-]+:.*?## ' Makefile | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'

.env:
	cp .env.example .env

up: .env fetch ## Start MySQL and CloudBeaver, wait until healthy
	$(COMPOSE) up -d --wait
	@echo
	@echo "  CloudBeaver: http://localhost:$(CLOUDBEAVER_PORT)  (login from .env)"
	@echo "  MySQL:       localhost:$(MYSQL_PORT)  user root"

down: ## Stop everything (data is kept)
	$(COMPOSE) down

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

reset: ## Wipe MySQL data and reload DATASETS (keeps CloudBeaver)
	$(COMPOSE) rm -sf mysql
	docker volume rm -f mysql_playground_mysql-data
	$(MAKE) up

reset-all: ## Wipe ALL data, including CloudBeaver scripts and settings
	$(COMPOSE) down -v
	$(MAKE) up
