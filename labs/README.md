# Labs

Optional extras beyond the main MySQL server. Each lab starts with its own command and is **off by default**. `make down` stops all of them, and their data is kept until you reset it.

| Lab | Start | What you get | Guide |
|---|---|---|---|
| PostgreSQL vs MySQL | `make postgres` | PostgreSQL 18 on `localhost:5433`, with `chinook` and `pagila` (Postgres Sakila) | [postgres-vs-mysql.md](postgres-vs-mysql.md) |
| MariaDB | `make mariadb` | MariaDB 11.4 on `localhost:3307`, with the same datasets as MySQL | [below](#mariadb) |
| Performance | already on | Slow query log, `pt-query-digest`, `sys` schema | [performance.md](performance.md) |
| Replication | `make replication` | A primary (`localhost:3310`) and a read-only replica (`localhost:3311`) | [replication.md](replication.md) |
| Monitoring | `make monitoring` | Live Grafana dashboards (http://localhost:3001) fed by Prometheus + mysqld_exporter. `make workload` generates load | [monitoring.md](monitoring.md) |
| Dashboards | `make metabase` | Metabase on http://localhost:3000, connected to every MySQL database | [below](#metabase) |

All the lab servers are in CloudBeaver's **Labs** folder. A connection only works while its lab is running.

## Memory

Each server needs RAM. Roughly:

| Service | RAM |
|---|---|
| MySQL (each of `mysql`, primary, replica) | 250–350 MB |
| CloudBeaver | 300 MB |
| PostgreSQL, MariaDB, Jupyter | under 100 MB each |
| Monitoring (Grafana + Prometheus + exporter) | about 230 MB together |
| **Metabase** | **about 1.4 GB** (capped by `METABASE_MAX_MEMORY` in `.env`) |

Start the labs you need and stop the rest:

```sh
docker compose stop metabase    # stop one lab, keep its data
make down                       # stop everything
```

## MariaDB

MariaDB started as a fork of MySQL. Most MySQL SQL runs unchanged, and it's a good way to find where the two have drifted apart.

```sh
make mariadb
make mariadb-shell db=sakila
```

Things to try, side by side with `make shell db=sakila`:

| Try | Difference |
|---|---|
| `SELECT VERSION();` | Both report their own version string |
| `CREATE TABLE scratch_j (j JSON); SHOW CREATE TABLE scratch_j;` | MySQL stores real binary JSON. MariaDB turns `JSON` into `LONGTEXT` plus a `json_valid` check |
| `CREATE SEQUENCE s; SELECT NEXTVAL(s);` | Sequences exist in MariaDB only |
| `CREATE TABLE t (id INT PRIMARY KEY, v INT) WITH SYSTEM VERSIONING;` then insert, update and `SELECT * FROM t FOR SYSTEM_TIME ALL;` | System-versioned tables keep every old version of a row. MariaDB only |
| `SHOW ENGINES;` | MariaDB has extra storage engines, e.g. Aria and SEQUENCE |

`MARIADB_DATASETS` in `.env` sets which datasets load. The default is the same as MySQL's: `course,sakila,world,chinook`.

The examples above change data, so try them in a scratch database (`CREATE DATABASE scratch; USE scratch;`), not in `sakila`.

## Metabase

Metabase turns queries into charts and dashboards.

```sh
make metabase
```

Open http://localhost:3000 and sign in as `admin@example.com` / `Playground1` (set in `.env`). The setup wizard is skipped, and every MySQL database is already connected.

- **New question → Native query** lets you write SQL, then pick a chart type for the result.
- **New question → Notebook editor** builds queries without SQL. Click **View the SQL** to see what it generated, which is a good way to learn.
- Created a new database (`make datagen`, `make load d=…`)? Run `make metabase` again and it adds the new ones.

Ideas:
1. A line chart of Chinook revenue per month (`DATE_FORMAT(InvoiceDate, '%Y-%m')`).
2. A bar chart of `shop_big` revenue per product category.
3. Put both on one dashboard and add a date filter.
