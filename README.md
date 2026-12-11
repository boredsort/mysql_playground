# MySQL Playground

A local MySQL 8 sandbox with sample databases and [CloudBeaver](https://dbeaver.com/docs/cloudbeaver/) (web SQL editor), all in Docker.

## Quick start

```sh
make up
```

The first run creates `.env` from `.env.example` and seeds the databases.

| What | Where | Login |
|---|---|---|
| CloudBeaver (web SQL editor) | http://localhost:8978 | `cbadmin` / `Playground1` |
| MySQL | `localhost:3306` | `root` / `example` |

In CloudBeaver, sign in (top right) and open the **MySQL Playground** connection. It is already set up.
Any other client (DBeaver, VS Code, MySQL Workbench) can connect to `localhost:3306`.

## Commands

| Command | Does |
|---|---|
| `make up` | Start everything and wait until it is ready |
| `make down` | Stop everything. Data is kept |
| `make shell` | Open the `mysql` client. `make shell db=sql_store` opens it on one database |
| `make run f=query.sql db=sql_store` | Run a SQL file and print the results as a table |
| `make logs` / `make logs s=mysql` | Follow the logs |
| `make reset` | Wipe the MySQL data and reseed from `scripts/`. CloudBeaver scripts are kept |
| `make reset-all` | Wipe everything, including CloudBeaver settings and saved scripts |

## Databases

| Database | Tables |
|---|---|
| `sql_store`, `store` | products, customers, orders, order_items, order_statuses, shippers, order_item_notes |
| `sql_invoicing`, `invoicing` | clients, invoices, payments, payment_methods |
| `sql_hr` | offices, employees (`reports_to` points to another employee, useful for self-joins) |
| `sql_inventory` | products |

## Good to know

- **Seed scripts only run on an empty database.** After editing anything in `scripts/`, run `make reset`.
- **Settings** are in `.env`: passwords, ports and the MySQL and CloudBeaver versions. `.env` is not committed.
- **Ports are bound to `127.0.0.1`**, so only this machine can connect. Set `BIND_ADDRESS=0.0.0.0` in `.env` to allow access from your network.
- **The CloudBeaver connection** is created from `cloudbeaver/initial-data-sources.conf` on CloudBeaver's first start only. After you change that file, run `make reset-all`.
