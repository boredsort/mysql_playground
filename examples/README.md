# SQL examples

A learning path of runnable queries against the playground's databases. Each file covers one topic and goes from easy to harder.

| # | File | Topics | Databases |
|---|---|---|---|
| 1 | [Basics](01-basics.md) | `SELECT`, `WHERE`, `ORDER BY`, `LIMIT`, `CASE`, dates | `sql_store` |
| 2 | [Joins](02-joins.md) | inner, outer, self and cross joins, `UNION` | `sql_store`, `sql_hr`, `sql_invoicing` |
| 3 | [Aggregation](03-aggregation.md) | `GROUP BY`, `HAVING`, `ROLLUP`, `GROUP_CONCAT` | `sql_invoicing`, `Chinook` |
| 4 | [Subqueries and CTEs](04-subqueries-ctes.md) | subqueries, `EXISTS`, `WITH`, recursive CTEs | `sql_invoicing`, `sql_hr`, `Chinook`, `sakila` |
| 5 | [Window functions](05-window-functions.md) | `ROW_NUMBER`, `RANK`, running totals, `LAG`, top N per group | `Chinook`, `employees` |
| 6 | [Changing data](06-modifying-data.md) | `INSERT`, `UPDATE`, `DELETE`, upserts, transactions | `sql_store` |
| 7 | [Views, procedures and triggers](07-views-procedures-triggers.md) | using and writing views, procedures, functions, triggers | `sakila`, `scratch` |
| 8 | [Performance](08-performance.md) | `EXPLAIN`, indexes, why a query is slow | `employees` |

Files 1–4 use the default datasets. File 5 partly, and file 8 fully, need the large `employees` dataset: run `make load d=employees` first.

## How to run the examples

Each section of a file starts with `USE <database>;`, so its queries work wherever you paste them. Run a file's sections in order.

### In CloudBeaver (browser)

1. Run `make up` and open http://localhost:8978.
2. Click **MySQL Playground** in the left panel, then **SQL** in the top toolbar (or press `Ctrl+]`). This opens a new SQL editor.
3. Paste a query from a file and run it:
   - `Ctrl+Enter` runs the statement under the cursor.
   - `Alt+X` runs the whole editor as a script, with one result tab per statement.
4. The results open in the grid below. You can sort, filter and export them from there.

Tips:
- Press `Ctrl+Space` for autocomplete on table and column names.
- Open the ER diagram by right-clicking a database and choosing **View diagram**. It is useful before writing joins.
- Sign in as `cbadmin` if you want to keep your own scripts.

### In the terminal

```sh
make shell db=sql_store        # mysql> prompt, then paste queries
```

Or save queries to a file and run all of them:

```sh
make run f=my-queries.sql db=sql_store
```

### In VS Code (or any other client)

Connect to `localhost:3306` as `root` with the password from `.env` (default `example`). For example, use the *Database Client* or *SQLTools* extension, then paste queries into a `.sql` file and run them.

## Don't worry about breaking things

- The examples that change data (file 6) run inside a transaction and end with `ROLLBACK`, so nothing is saved.
- The examples that create objects (files 7 and 8) drop them again at the end of the section.
- If anything does get messed up, `make reset` rebuilds every database from scratch in about 20 seconds.

## Practising

Every section ends with a **Try it** challenge, with no answer given. Write your own query in a CloudBeaver tab and check the results make sense.
