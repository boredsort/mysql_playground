# 8. Performance: EXPLAIN and indexes

> Requires `make load d=employees` (300k employees, 2.8M salary rows). Small tables are always fast, so you need real volume to see the difference an index makes.

```sql
USE employees;

SELECT COUNT(*) FROM employees;
SELECT COUNT(*) FROM salaries;
```

## Reading EXPLAIN

`EXPLAIN` shows how MySQL plans to run a query, without running it. The key columns are:

| Column | Meaning |
|---|---|
| `type` | `ALL` = full table scan (bad on big tables). `ref` / `range` / `const` = using an index (good) |
| `key` | The index actually used (`NULL` = none) |
| `rows` | Roughly how many rows MySQL expects to read |
| `Extra` | `Using index` = answered from the index alone. `Using filesort` / `Using temporary` = extra work |

## Without an index, then with one

`last_name` has no index, so MySQL reads all ~300k rows:

```sql
EXPLAIN SELECT * FROM employees WHERE last_name = 'Facello';
```

`EXPLAIN ANALYZE` actually runs the query and shows the real time taken:

```sql
EXPLAIN ANALYZE SELECT * FROM employees WHERE last_name = 'Facello';
```

Now add an index and compare. `type` becomes `ref`, `rows` drops to about 200, and it gets much faster:

```sql
CREATE INDEX idx_last_name ON employees (last_name);

EXPLAIN SELECT * FROM employees WHERE last_name = 'Facello';
EXPLAIN ANALYZE SELECT * FROM employees WHERE last_name = 'Facello';
```

## Composite indexes and the leftmost prefix

An index on `(last_name, first_name)` helps queries that filter on `last_name`, or on both columns. It can't help a filter on `first_name` alone.

```sql
CREATE INDEX idx_name ON employees (last_name, first_name);

EXPLAIN SELECT * FROM employees WHERE last_name = 'Facello' AND first_name = 'Georgi';  -- uses idx_name
EXPLAIN SELECT * FROM employees WHERE first_name = 'Georgi';                            -- full scan
```

## Covering indexes

When every column the query needs is in the index, MySQL never reads the table itself. `Extra` then shows `Using index`:

```sql
EXPLAIN SELECT last_name, first_name FROM employees WHERE last_name = 'Facello';
```

## Functions on a column stop index use

Wrapping the column in a function hides it from the index:

```sql
CREATE INDEX idx_hire_date ON employees (hire_date);

EXPLAIN SELECT COUNT(*) FROM employees WHERE YEAR(hire_date) = 1990;   -- type=index: reads all ~300k entries

EXPLAIN SELECT COUNT(*) FROM employees                                 -- type=range: reads only ~48k
WHERE hire_date >= '1990-01-01' AND hire_date < '1991-01-01';
```

Both return the same count. The first still has to read every entry in the index and run `YEAR()` on each one. The second jumps straight to the 1990 range.

## A slow aggregate

This is the average current salary per department, which joins 2.8M salary rows:

```sql
EXPLAIN ANALYZE
SELECT d.dept_name, ROUND(AVG(s.salary)) AS avg_salary
FROM salaries s
JOIN dept_emp de   ON de.emp_no = s.emp_no AND de.to_date = '9999-01-01'
JOIN departments d ON d.dept_no = de.dept_no
WHERE s.to_date = '9999-01-01'
GROUP BY d.dept_name;
```

Look for the step with the highest `actual time` in the output. That is where the time goes.

**Try it:** add an index on `salaries (to_date)` and run the query above again. Did it help? Why, or why not? Hint: how many rows match `'9999-01-01'`? Drop the index when you're done.

## Clean up

Remove the indexes so the next person starts from the original schema:

```sql
DROP INDEX idx_last_name ON employees;
DROP INDEX idx_name      ON employees;
DROP INDEX idx_hire_date ON employees;
```

`make reset` also restores everything.
