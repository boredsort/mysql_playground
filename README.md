# MySQL Playground

A local MySQL 8 sandbox for learning and experimenting with SQL, all in Docker. It includes sample databases, the [CloudBeaver](https://dbeaver.com/docs/cloudbeaver/) web SQL editor, lessons, checked exercises, Jupyter notebooks and a fake-data generator.

## Quick start

```sh
make up
```

The first run creates `.env` from `.env.example`, downloads the sample datasets and loads them (about 20 seconds).

| What | Where | Login |
|---|---|---|
| CloudBeaver (web SQL editor) | http://localhost:8978 | `cbadmin` / `Playground1` |
| MySQL | `localhost:3306` | `root` / `example` |
| JupyterLab (optional, `make jupyter`) | http://localhost:8888 | none |

CloudBeaver opens with the **MySQL Playground** connection ready, with no sign-in needed. Sign in as `cbadmin` to change settings, and to keep your saved SQL scripts in a personal project. Set `CLOUDBEAVER_ANONYMOUS_ACCESS=false` in `.env` to require signing in.
Any other client (DBeaver, VS Code, MySQL Workbench) can connect to `localhost:3306`.

## Learning SQL

1. **Read:** [examples/](examples/README.md) is a learning path of runnable queries, from `SELECT` basics through joins, CTEs and window functions to indexes and `EXPLAIN`. It also explains how to run queries in CloudBeaver, the terminal or VS Code.
2. **Practise:** [exercises/](exercises/README.md) has 20 exercises. Write your answer in the file, then `make check` tells you whether it's right and what's off.
3. **Explore:** `make jupyter` opens JupyterLab with SQL notebooks. Run queries, keep the results in pandas and chart them. Start with `notebooks/01-getting-started.ipynb`.
4. **Scale up:** `make datagen` builds a fake shop database (`shop_big`) of any size, to see how queries and indexes behave with lots of data.
5. **Go further:** [labs/](labs/README.md) has optional extras, each started with its own command:
   - PostgreSQL and MariaDB with the same data, to compare dialects
   - a performance lab (slow query log, `pt-query-digest`, `sys` schema)
   - a primary/replica replication lab
   - live monitoring dashboards (Grafana + Prometheus)
   - Metabase dashboards

## Commands

| Command | Does |
|---|---|
| `make up` | Start everything and wait until it is ready |
| `make down` | Stop everything. Data is kept |
| `make shell` | Open the `mysql` client. `make shell db=sql_store` opens it on one database |
| `make run f=query.sql db=sql_store` | Run a SQL file and print the results as a table |
| `make logs` / `make logs s=mysql` | Follow the logs |
| `make datasets` | List the datasets, which are downloaded (`*`) and which load on reset |
| `make load d=employees` | Download and load one dataset into the running database |
| `make check` / `make check x=01-basics/01` | Check your exercise answers |
| `make solution x=01-basics/01` | Show an exercise's reference solution |
| `make jupyter` | Start JupyterLab. The first run builds the image, which takes a few minutes. `make down` stops it |
| `make datagen` | Create `shop_big`: 10k customers, 100k orders, about 220k order items, in about 10 seconds |
| `make datagen customers=100000 orders=1000000` | Same, but bigger (about 1 minute, under 50 MB RAM). Other options: `products=`, `seed=`, `end=2025-12-31` (latest date in the data), `db=` (database name) |
| `make postgres` / `make psql db=pagila` | PostgreSQL lab on `localhost:5433` |
| `make mariadb` / `make mariadb-shell` | MariaDB lab on `localhost:3307` |
| `make slowlog` / `make digest` | Performance lab: the slow query log, and a summary of it |
| `make replication` / `make replication-status` | Replication lab: primary on `3310`, replica on `3311`. `make replication-reset` rebuilds them |
| `make monitoring` / `make workload` | Live Grafana dashboards on http://localhost:3001, and load to watch on them (`c=` clients, `t=` seconds) |
| `make metabase` | Metabase on http://localhost:3000, with every MySQL database connected |
| `make shell s=mysql-replica` | A shell on another MySQL server (`mysql-primary`, `mysql-replica`) |
| `make reset` | Wipe the MySQL data and reload the datasets in `DATASETS`. CloudBeaver scripts are kept |
| `make reset-cloudbeaver` | Wipe only CloudBeaver's settings and saved scripts, so it reloads its preset connections |
| `make reset-all` | Wipe everything, including every lab and CloudBeaver's settings and saved scripts |

## Datasets

`DATASETS` in `.env` sets which datasets load on first start and on `make reset`. The default is `course,sakila,world,chinook`.
To add one, either run `make load d=<name>`, or add it to `DATASETS` and run `make reset`.

| Dataset | Databases | Size | Good for |
|---|---|---|---|
| `course` | `sql_store`, `sql_invoicing`, `sql_hr`, `sql_inventory`, plus `store` and `invoicing` | tiny | SELECT, JOIN, GROUP BY basics. In `sql_hr`, `reports_to` points to another employee, useful for self-joins |
| `sakila` | `sakila` | 16k rentals | DVD rental store: views, stored procedures, triggers, full-text search |
| `world` | `world` | 4k cities | Countries, cities and languages. Quick tests |
| `chinook` | `Chinook` | 3.5k tracks | Music store: invoices and customers, reporting queries, window functions |
| `northwind` | `northwind` | small | Classic orders, suppliers and inventory business model |
| `employees` | `employees` | 2.8M salary rows | Indexes, `EXPLAIN`, slow queries. Takes about 2 minutes to load |
| `pg-chinook`, `pg-pagila` | `chinook`, `pagila` (PostgreSQL) | same as above | Loaded by `make postgres` for the [PostgreSQL lab](labs/postgres-vs-mysql.md). Set with `PG_DATASETS` |

`course` is stored in the repo. The others are downloaded on demand into `datasets/<name>/data/`, which is not committed.

**Adding your own dataset:**
1. Create `datasets/<name>/load.list`, listing the SQL files to run in order.
2. Put the SQL files in the repo next to it. Or, if they should be downloaded instead, add a `fetch.sh` that downloads them into `data/`.

## Good to know

- **Datasets only load on an empty database.** After changing `DATASETS` or a dataset's files, run `make reset`, or use `make load d=<name>`.
- **Settings** are in `.env`: passwords, ports and the MySQL and CloudBeaver versions. `.env` is not committed.
- **Ports are bound to `127.0.0.1`**, so only this machine can connect. Set `BIND_ADDRESS=0.0.0.0` in `.env` to allow access from your network.
- **Generated databases (`make datagen`) are not datasets**, so `make reset` removes them. Run `make datagen` again; the same `seed` and `end` date always give exactly the same data.
- **CloudBeaver's connections** are created from `cloudbeaver/initial-data-sources.conf` on CloudBeaver's first start only. After you change that file, run `make reset-cloudbeaver`.
- **Watch your RAM.** The core setup uses about 600 MB. Metabase alone uses about 1.4 GB. Start only the labs you need (see [labs/README.md](labs/README.md#memory)).
