COMPOSE := docker compose
# Creates .env from .env.example on first use
-include .env
CLOUDBEAVER_PORT ?= 8978
MYSQL_PORT ?= 3306
DATASETS ?= course,sakila,world,chinook
JUPYTER_PORT ?= 8888
PG_DATASETS ?= pg-chinook,pg-pagila
MARIADB_DATASETS ?= course,sakila,world,chinook
POSTGRES_PORT ?= 5433
MARIADB_PORT ?= 3307
METABASE_PORT ?= 3000
GRAFANA_PORT ?= 3001
PROMETHEUS_PORT ?= 9090
# Jupyter runs as your user so notebooks it saves aren't owned by root
export HOST_UID := $(shell id -u)
export HOST_GID := $(shell id -g)
# `down` and `reset-all` must also reach the optional services
ALL_PROFILES := --profile '*'
# $(call mysql_cli,<extra flags>) - mysql client inside the container, using its root password
mysql_cli = sh -c 'MYSQL_PWD="$$MYSQL_ROOT_PASSWORD" exec mysql -uroot $(1) $(db)'

.DEFAULT_GOAL := help
.PHONY: help up mysql-ready down restart ps logs shell run datasets fetch load check solution jupyter datagen slowlog digest postgres psql mariadb mariadb-shell replication replication-status replication-reset metabase monitoring workload reset reset-cloudbeaver reset-all

help: ## Show this help
	@grep -hE '^[a-zA-Z_-]+:.*?## ' Makefile | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-19s\033[0m %s\n", $$1, $$2}'

.env:
	cp .env.example .env

up: .env fetch ## Start MySQL and CloudBeaver, wait until healthy
	$(COMPOSE) up -d --wait
	@echo
	@echo "  CloudBeaver: http://localhost:$(CLOUDBEAVER_PORT)  (login from .env)"
	@echo "  MySQL:       localhost:$(MYSQL_PORT)  user root"

# Every target that needs MySQL goes through here, so the datasets are always
# downloaded before MySQL's first start (it only loads them on an empty volume).
mysql-ready: .env fetch
	@$(COMPOSE) up -d --wait mysql

down: ## Stop everything, including Jupyter (data is kept)
	$(COMPOSE) $(ALL_PROFILES) down

restart: down up ## Restart everything

ps: ## Show container status
	$(COMPOSE) ps

logs: ## Follow logs (make logs s=mysql for one service)
	$(COMPOSE) logs -f $(s)

shell: ## Open a mysql client shell (make shell db=sql_store, s=mysql-replica for another server)
	$(COMPOSE) exec $(or $(s),mysql) $(call mysql_cli)

run: ## Run a .sql file (make run f=path/to/file.sql db=sql_store)
	@test -n "$(f)" || (echo "usage: make run f=file.sql [db=name]"; exit 1)
	$(COMPOSE) exec -T mysql $(call mysql_cli,--table) < $(f)

datasets: ## List datasets (* = downloaded) and which servers load them
	@for d in datasets/*/; do n=$$(basename $$d); \
	  if [ ! -f $$d/fetch.sh ] || [ -f $$d/data/.done ]; then m='*'; else m=' '; fi; \
	  on=''; \
	  case ",$(DATASETS),"         in *",$$n,"*) on="$$on mysql";; esac; \
	  case ",$(MARIADB_DATASETS)," in *",$$n,"*) on="$$on mariadb";; esac; \
	  case ",$(PG_DATASETS),"      in *",$$n,"*) on="$$on postgres";; esac; \
	  printf "  %s %-11s %s\n" "$$m" "$$n" "$${on:+loaded by:$$on}"; done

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

jupyter: mysql-ready ## Start JupyterLab with SQL notebooks (http://localhost:8888)
	$(COMPOSE) --profile jupyter up -d --wait --build jupyter
	@echo
	@echo "  JupyterLab: http://localhost:$(JUPYTER_PORT)  (notebooks/ folder)"

datagen: mysql-ready ## Generate a fake shop database (make datagen customers=50000 orders=500000 db=shop_big)
	$(COMPOSE) --profile tools run --rm --build datagen \
	  $(if $(db),--db $(db)) $(if $(customers),--customers $(customers)) \
	  $(if $(products),--products $(products)) $(if $(orders),--orders $(orders)) \
	  $(if $(seed),--seed $(seed)) $(if $(end),--end-date $(end))

## ---- Phase 4 labs (see labs/) ----

slowlog: ## Show the last entries of MySQL's slow query log
	@$(COMPOSE) exec -T mysql sh -c 'tail -n $(or $(n),40) /var/lib/mysql/slow.log'

digest: ## Summarise the slow query log with pt-query-digest (Percona Toolkit)
	$(COMPOSE) --profile tools run --rm toolkit pt-query-digest --no-version-check --limit $(or $(n),5) /mysql/slow.log

postgres: .env ## Start PostgreSQL with chinook + pagila (localhost:5433)
	@./datasets/fetch.sh $(PG_DATASETS)
	$(COMPOSE) --profile postgres up -d --wait postgres
	@echo
	@echo "  PostgreSQL: localhost:$(POSTGRES_PORT)  user postgres  (make psql db=pagila)"

psql: ## Open a psql shell (make psql db=pagila)
	$(COMPOSE) exec postgres psql -U postgres $(db)

mariadb: .env ## Start MariaDB with the same datasets as MySQL (localhost:3307)
	@./datasets/fetch.sh $(MARIADB_DATASETS)
	$(COMPOSE) --profile mariadb up -d --wait mariadb
	@echo
	@echo "  MariaDB: localhost:$(MARIADB_PORT)  user root  (make mariadb-shell db=sakila)"

mariadb-shell: ## Open a MariaDB client shell (make mariadb-shell db=sakila)
	$(COMPOSE) exec mariadb sh -c 'MYSQL_PWD="$$MARIADB_ROOT_PASSWORD" exec mariadb -uroot $(db)'

replication: .env ## Start a primary (3310) + replica (3311) pair
	$(COMPOSE) --profile replication up -d --wait mysql-primary mysql-replica
	$(COMPOSE) --profile replication run --rm replication-setup
	@$(MAKE) --no-print-directory replication-status

replication-status: ## Show whether the replica is connected and caught up
	@$(COMPOSE) exec -T mysql-replica sh -c 'MYSQL_PWD="$$MYSQL_ROOT_PASSWORD" mysql -uroot -e "SHOW REPLICA STATUS\G"' \
	  | grep -E 'Replica_IO_Running:|Replica_SQL_Running:|Seconds_Behind_Source|Last_(IO|SQL)_Error:|Executed_Gtid_Set' | sed 's/^ */  /'

replication-reset: ## Wipe the primary + replica and set them up again
	$(COMPOSE) --profile replication rm -sf mysql-primary mysql-replica
	docker volume rm -f mysql_playground_replication-primary-data mysql_playground_replication-replica-data
	$(MAKE) --no-print-directory replication

metabase: mysql-ready ## Start Metabase dashboards (http://localhost:3000), set up on first run
	$(COMPOSE) --profile metabase up -d --wait metabase
	@./docker/metabase/setup.sh

monitoring: mysql-ready ## Start Prometheus + Grafana dashboards (http://localhost:3001)
	@$(COMPOSE) exec -T mysql $(call mysql_cli) < docker/monitoring/exporter-user.sql
	@if $(COMPOSE) --profile replication ps --status running --services 2>/dev/null | grep -qx mysql-primary; then \
	  $(COMPOSE) --profile replication exec -T mysql-primary $(call mysql_cli) < docker/monitoring/exporter-user.sql; fi
	$(COMPOSE) --profile monitoring up -d --wait mysqld-exporter prometheus grafana
	@echo
	@echo "  Grafana:    http://localhost:$(GRAFANA_PORT)  (dashboard opens on the home page)"
	@echo "  Prometheus: http://localhost:$(PROMETHEUS_PORT)"

workload: mysql-ready ## Generate load on sakila to watch on the dashboards (make workload c=8 t=60)
	$(COMPOSE) --profile monitoring run --rm \
	  -e CLIENTS=$(or $(c),8) -e SECONDS_TO_RUN=$(or $(t),60) workload

reset: ## Wipe MySQL data and reload DATASETS (keeps CloudBeaver)
	$(COMPOSE) rm -sf mysql
	docker volume rm -f mysql_playground_mysql-data
	$(MAKE) up

reset-cloudbeaver: ## Wipe CloudBeaver's settings/scripts so it reloads its preset connections
	$(COMPOSE) rm -sf cloudbeaver
	docker volume rm -f mysql_playground_cloudbeaver-data
	$(COMPOSE) up -d --wait cloudbeaver

reset-all: ## Wipe ALL data, including CloudBeaver scripts and settings
	$(COMPOSE) $(ALL_PROFILES) down -v
	$(MAKE) up
