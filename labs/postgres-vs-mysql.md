# PostgreSQL vs MySQL

The same data is in both servers, so you can run equivalent queries side by side and see where the SQL dialects differ.

| Data | MySQL | PostgreSQL |
|---|---|---|
| Music store | `Chinook` (`PascalCase` names: `Invoice.BillingCountry`) | `chinook` (`snake_case` names: `invoice.billing_country`) |
| DVD rental | `sakila` | `pagila` (the same rows, ported to Postgres) |

Every code block's first line says which server and database to run it in.

```sh
make postgres            # starts PostgreSQL 18 on localhost:5433
make psql db=chinook     # psql shell
make shell db=Chinook    # MySQL shell, for comparison
```

In CloudBeaver, open **Labs → PostgreSQL (make postgres)**.

psql basics: `\l` lists databases, `\c pagila` switches database, `\dt` lists tables, `\d film` describes a table, `\x` toggles vertical output, and `\q` quits.

---

## 1. Names and quoting

MySQL quotes names with backticks; Postgres (and standard SQL) uses double quotes. Postgres folds unquoted names to lowercase, which is why its Chinook uses `snake_case`.

```sql
-- MySQL · Chinook
SELECT `BillingCountry`, COUNT(*) FROM Invoice GROUP BY `BillingCountry` LIMIT 3;
```

```postgresql
-- PostgreSQL · chinook
SELECT billing_country, COUNT(*) FROM invoice GROUP BY billing_country LIMIT 3;
```

In Postgres, a string in double quotes is a *name*, not text: `WHERE country = "Brazil"` is an error. Text always uses single quotes, in both servers.

## 2. Joining text

```sql
-- MySQL · Chinook   (|| means OR by default, so use CONCAT)
SELECT CONCAT(FirstName, ' ', LastName) AS name FROM Customer LIMIT 3;
```

```postgresql
-- PostgreSQL · chinook   (|| joins text; CONCAT works too)
SELECT first_name || ' ' || last_name AS name FROM customer LIMIT 3;
```

## 3. Case-insensitive matching

MySQL's default collation already ignores case. Postgres compares case-sensitively, and has `ILIKE` for the case-insensitive version:

```sql
-- MySQL · Chinook   (matches 'Rock', 'rock', 'ROCK')
SELECT Name FROM Genre WHERE Name LIKE 'rock%';
```

```postgresql
-- PostgreSQL · chinook   (LIKE finds nothing; ILIKE matches)
SELECT name FROM genre WHERE name LIKE 'rock%';
SELECT name FROM genre WHERE name ILIKE 'rock%';
```

## 4. Dates

```sql
-- MySQL · Chinook
SELECT DATE_FORMAT(InvoiceDate, '%Y-%m') AS month, SUM(Total)
FROM Invoice GROUP BY month ORDER BY month LIMIT 3;
```

```postgresql
-- PostgreSQL · chinook   (date_trunc + to_char)
SELECT to_char(date_trunc('month', invoice_date), 'YYYY-MM') AS month, SUM(total)
FROM invoice GROUP BY 1 ORDER BY 1 LIMIT 3;
```

Postgres can also generate a series natively, where MySQL needs a recursive CTE:

```postgresql
-- PostgreSQL · any database
SELECT d::date AS day
FROM generate_series('2025-01-01'::date, '2025-01-07', interval '1 day') AS d;
```

## 5. GROUP BY strictness

MySQL with `ONLY_FULL_GROUP_BY` (the default) rejects columns that aren't grouped. Postgres is the same, but it also accepts any column of a table whose **primary key** is grouped:

```postgresql
-- PostgreSQL · chinook   (fine: customer_id is the PK, so name/country are known)
SELECT c.customer_id, c.first_name, c.country, SUM(i.total) AS spent
FROM customer c JOIN invoice i USING (customer_id)
GROUP BY c.customer_id
ORDER BY spent DESC LIMIT 3;
```

MySQL 8 accepts this too: it also works out that the other columns depend on the grouped primary key.

## 6. Features only Postgres has

`DISTINCT ON` takes the first row per group, without a window function:

```postgresql
-- PostgreSQL · chinook   (each customer's most recent invoice)
SELECT DISTINCT ON (customer_id) customer_id, invoice_id, invoice_date
FROM invoice
ORDER BY customer_id, invoice_date DESC
LIMIT 5;
```

`FILTER` gives conditional aggregates:

```postgresql
-- PostgreSQL · pagila
SELECT
  COUNT(*)                                     AS films,
  COUNT(*) FILTER (WHERE rating = 'PG-13')     AS pg13,
  AVG(length) FILTER (WHERE rating = 'R')      AS avg_length_r
FROM film;
```

MySQL gets the same results with `SUM(CASE WHEN … THEN 1 ELSE 0 END)`:

```sql
-- MySQL · sakila
SELECT COUNT(*) AS films,
       SUM(CASE WHEN rating = 'PG-13' THEN 1 ELSE 0 END) AS pg13,
       AVG(CASE WHEN rating = 'R' THEN length END)       AS avg_length_r
FROM film;
```

`RETURNING` gets back the rows you just changed:

```postgresql
-- PostgreSQL · pagila
BEGIN;
UPDATE film SET rental_rate = rental_rate + 1 WHERE film_id <= 3
RETURNING film_id, title, rental_rate;
ROLLBACK;
```

Arrays are a real column type. Pagila's `special_features` is a `text[]`:

```postgresql
-- PostgreSQL · pagila
SELECT title, special_features
FROM film
WHERE 'Deleted Scenes' = ANY (special_features)
LIMIT 3;
```

In MySQL's Sakila, the same column is a `SET`, which is MySQL-specific:

```sql
-- MySQL · sakila
SELECT title, special_features FROM film
WHERE FIND_IN_SET('Deleted Scenes', special_features)
LIMIT 3;
```

## 7. Upserts

```sql
-- MySQL · Chinook
START TRANSACTION;
INSERT INTO Genre (GenreId, Name) VALUES (1, 'Rock') AS new
ON DUPLICATE KEY UPDATE Name = new.Name;
ROLLBACK;
```

```postgresql
-- PostgreSQL · chinook   (you name the conflicting column)
BEGIN;
INSERT INTO genre (genre_id, name) VALUES (1, 'Rock')
ON CONFLICT (genre_id) DO UPDATE SET name = EXCLUDED.name
RETURNING *;
ROLLBACK;
```

## 8. Transactions and DDL

In Postgres, even `CREATE TABLE` and `DROP TABLE` can be rolled back. In MySQL, DDL commits immediately.

```postgresql
-- PostgreSQL · pagila
BEGIN;
CREATE TABLE temp_test (id int);
DROP TABLE film_actor CASCADE;   -- scary...
ROLLBACK;                        -- ...and undone
SELECT COUNT(*) FROM film_actor;
```

## 9. EXPLAIN

Both have `EXPLAIN ANALYZE`, but the output looks very different:

```sql
-- MySQL · sakila
EXPLAIN ANALYZE SELECT * FROM rental WHERE customer_id = 1;
```

```postgresql
-- PostgreSQL · pagila
EXPLAIN ANALYZE SELECT * FROM rental WHERE customer_id = 1;
```

Pagila's `payment` table is **partitioned** by month (`payment_p2022_01`, …). Postgres only scans the partitions it needs:

```postgresql
-- PostgreSQL · pagila
EXPLAIN SELECT SUM(amount) FROM payment
WHERE payment_date >= '2022-03-01' AND payment_date < '2022-04-01';
```

## Try it

1. In both `sakila` and `pagila`, find the 5 longest films (`film.length`). Do the results match?
2. Rewrite example 6's `DISTINCT ON` query for MySQL with `ROW_NUMBER()`.
3. Try example 3's case-sensitivity with `=` instead of `LIKE` in both servers.
