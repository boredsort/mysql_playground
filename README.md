# MySQL Playground

A local MySQL 8 sandbox with sample databases and [CloudBeaver](https://dbeaver.com/docs/cloudbeaver/) (web SQL editor), all in Docker.

## Quick start

```sh
make up
```

The first run creates `.env` from `.env.example`, downloads the sample datasets and loads them (about 20 seconds).

| What | Where | Login |
|---|---|---|
| CloudBeaver (web SQL editor) | http://localhost:8978 | `cbadmin` / `Playground1` |
| MySQL | `localhost:3306` | `root` / `example` |

CloudBeaver opens with the **MySQL Playground** connection ready, with no sign-in needed. Sign in as `cbadmin` to change settings, and to keep your saved SQL scripts in a personal project. Set `CLOUDBEAVER_ANONYMOUS_ACCESS=false` in `.env` to require signing in.
Any other client (DBeaver, VS Code, MySQL Workbench) can connect to `localhost:3306`.

## Learning SQL

[examples/](examples/README.md) has a learning path of runnable queries for these databases, from `SELECT` basics through joins, CTEs and window functions to indexes and `EXPLAIN`. It also explains how to run them in CloudBeaver, the terminal or VS Code.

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
| `make reset` | Wipe the MySQL data and reload the datasets in `DATASETS`. CloudBeaver scripts are kept |
| `make reset-all` | Wipe everything, including CloudBeaver settings and saved scripts |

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

`course` is stored in the repo. The others are downloaded on demand into `datasets/<name>/data/`, which is not committed.

**Adding your own dataset:**
1. Create `datasets/<name>/load.list`, listing the SQL files to run in order.
2. Put the SQL files in the repo next to it. Or, if they should be downloaded instead, add a `fetch.sh` that downloads them into `data/`.

## Good to know

- **Datasets only load on an empty database.** After changing `DATASETS` or a dataset's files, run `make reset`, or use `make load d=<name>`.
- **Settings** are in `.env`: passwords, ports and the MySQL and CloudBeaver versions. `.env` is not committed.
- **Ports are bound to `127.0.0.1`**, so only this machine can connect. Set `BIND_ADDRESS=0.0.0.0` in `.env` to allow access from your network.
- **The CloudBeaver connection** is created from `cloudbeaver/initial-data-sources.conf` on CloudBeaver's first start only. After you change that file, run `make reset-all`.
