# Performance lab

Find slow queries the way you would on a real server: the slow query log, `pt-query-digest`, and MySQL's `sys` schema. Then fix them and prove the fix worked.

This builds on [examples/08-performance.md](../examples/08-performance.md), which covers how to read `EXPLAIN`.

## Setup

You need data big enough to be slow:

```sh
make datagen                  # shop_big: 10k customers, 100k orders, 220k order items
make load d=employees         # optional: 2.8M salary rows
```

The slow query log is always on. It records every query that takes longer than `SLOW_QUERY_SECONDS` (default `1`, set in `.env`).

## 1. Make the server log more

One second is a high bar for these tables. Lower it for this session (it goes back to normal on restart):

```sql
SET GLOBAL  long_query_time = 0.05;   -- 50 ms, for connections opened from now on
SET SESSION long_query_time = 0.05;   -- ...and for this one, which keeps its old value otherwise
```

If you run the workload from a different tab or connection, reconnect it first.

Also clear the `sys` statistics, so you only see this lab's queries:

```sql
CALL sys.ps_truncate_all_tables(FALSE);
```

## 2. Run a "workload"

These are typical shop queries. Run them a few times each, in CloudBeaver or `make shell db=shop_big`:

```sql
USE shop_big;

-- Log in: find a customer by email
SELECT * FROM customers WHERE email = 'danielle.johnson1@yahoo.com';

-- Order history page
SELECT o.order_id, o.order_date, o.status, SUM(oi.quantity * oi.unit_price) AS total
FROM orders o JOIN order_items oi USING (order_id)
WHERE o.customer_id = 42
GROUP BY o.order_id, o.order_date, o.status
ORDER BY o.order_date DESC;

-- Back office: orders waiting to ship this year
SELECT COUNT(*) FROM orders
WHERE status = 'paid' AND order_date >= MAKEDATE(YEAR(CURDATE()), 1);

-- Report: revenue per category
SELECT p.category, SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi JOIN products p USING (product_id)
GROUP BY p.category ORDER BY revenue DESC;
```

## 3. Find the slow queries

**The slow log** is the raw record:

```sh
make slowlog          # last 40 lines (n=100 for more)
```

Each entry shows `Query_time`, `Rows_examined` and `Rows_sent`. If `Rows_examined` is much larger than `Rows_sent`, the query is reading rows it then throws away, which usually means a missing index.

**`pt-query-digest`** groups similar queries together (the same query with different values counts as one) and ranks them by total time:

```sh
make digest           # top 5 (n=10 for more)
```

Read the *Profile* table first. `Response time` is the share of all slow time that went to each query. Fix the top one first.

**The `sys` schema** answers the same question from live server statistics, with no log needed:

```sql
-- Which statements cost the most time in total?
-- (x$ views hold raw numbers, so they sort correctly; the plain views hold text like '9.69 ms')
SELECT LEFT(query, 70) AS query, exec_count,
       format_pico_time(total_latency) AS total_time,
       rows_examined_avg, rows_sent_avg
FROM sys.x$statement_analysis
WHERE db = 'shop_big'
ORDER BY total_latency DESC
LIMIT 5;

-- Which ones read whole tables?
SELECT LEFT(query, 70) AS query, exec_count, no_index_used_count, rows_examined_avg
FROM sys.statements_with_full_table_scans
WHERE db = 'shop_big'
ORDER BY rows_examined_avg DESC
LIMIT 5;

-- Which tables are read the most?
SELECT table_name, rows_fetched, format_pico_time(fetch_latency) AS fetch_time
FROM sys.x$schema_table_statistics
WHERE table_schema = 'shop_big'
ORDER BY rows_fetched DESC;
```

## 4. Fix them

Check the plan, add an index, then check again:

```sql
USE shop_big;

EXPLAIN SELECT * FROM customers WHERE email = 'danielle.johnson1@yahoo.com';   -- type: ALL
CREATE INDEX idx_customers_email ON customers (email);
EXPLAIN SELECT * FROM customers WHERE email = 'danielle.johnson1@yahoo.com';   -- type: ref, rows: 1
```

The order history page filters on `customer_id`. That column already has an index, because foreign keys get one automatically, so look at the next step of its plan:

```sql
EXPLAIN ANALYZE
SELECT o.order_id, o.order_date, o.status, SUM(oi.quantity * oi.unit_price) AS total
FROM orders o JOIN order_items oi USING (order_id)
WHERE o.customer_id = 42
GROUP BY o.order_id, o.order_date, o.status
ORDER BY o.order_date DESC;
```

The back-office query filters on two columns. A **composite index** with the `=` column first, then the range column, serves both:

```sql
EXPLAIN SELECT COUNT(*) FROM orders
WHERE status = 'paid' AND order_date >= MAKEDATE(YEAR(CURDATE()), 1);   -- ALL, ~100k rows

CREATE INDEX idx_orders_status_date ON orders (status, order_date);

EXPLAIN SELECT COUNT(*) FROM orders
WHERE status = 'paid' AND order_date >= MAKEDATE(YEAR(CURDATE()), 1);   -- range, a few thousand rows
```

Now run `CALL sys.ps_truncate_all_tables(FALSE);`, re-run the workload from step 2, and repeat the `sys` queries from step 3. The two fixed queries leave the full-table-scan list, and their `rows_examined_avg` falls from 10,000 and 100,000 to a handful.

Only the revenue report stays slow enough for the slow log. See *Try it* below for why.

## 5. Indexes cost something too

Every index slows down writes and uses disk. `sys` shows indexes that nothing has used since the server started:

```sql
SELECT object_name AS table_name, index_name
FROM sys.schema_unused_indexes
WHERE object_schema = 'shop_big';
```

`EXPLAIN` doesn't count as use, so an index you just created shows up here until a real query reads it.

…and indexes made unnecessary by another one:

```sql
CREATE INDEX idx_orders_status ON orders (status);   -- the left part of idx_orders_status_date

SELECT table_name, redundant_index_name, dominant_index_name
FROM sys.schema_redundant_indexes
WHERE table_schema = 'shop_big';

DROP INDEX idx_orders_status ON orders;
```

## Try it

1. Find which `employees` query is the slowest from [examples/08-performance.md](../examples/08-performance.md) using only `make digest`.
2. The revenue-per-category report has to read every order item, so no index can save it. Explain why. What could? (Hint: a summary table that's updated when orders change.)
3. Generate 10x more data (`make datagen customers=100000 orders=1000000`) and compare query times with and without your indexes.

## Clean up

```sql
SET GLOBAL long_query_time = 1;
SET SESSION long_query_time = 1;
DROP INDEX idx_customers_email ON shop_big.customers;
DROP INDEX idx_orders_status_date ON shop_big.orders;
```

Or run `make datagen` again, which rebuilds `shop_big` without your indexes.
