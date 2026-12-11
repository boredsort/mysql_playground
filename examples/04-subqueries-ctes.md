# 4. Subqueries and CTEs

## Subqueries

```sql
USE sql_invoicing;
```

A subquery that returns one value. Here, invoices above the average:

```sql
SELECT invoice_id, client_id, invoice_total
FROM invoices
WHERE invoice_total > (SELECT AVG(invoice_total) FROM invoices);
```

A subquery that returns a list. Here, clients with no invoices:

```sql
SELECT * FROM clients
WHERE client_id NOT IN (SELECT DISTINCT client_id FROM invoices);
```

`EXISTS` checks whether any matching row exists. It is often faster than `IN` for large lists:

```sql
SELECT * FROM clients c
WHERE EXISTS (SELECT 1 FROM invoices i WHERE i.client_id = c.client_id);
```

### Correlated subqueries

The inner query refers to the outer row, so it runs once per row.

Invoices larger than *that client's* average:

```sql
SELECT i.invoice_id, i.client_id, i.invoice_total
FROM invoices i
WHERE i.invoice_total > (
  SELECT AVG(invoice_total) FROM invoices WHERE client_id = i.client_id
);
```

Employees who earn more than the average in their office:

```sql
USE sql_hr;

SELECT e.first_name, e.last_name, e.office_id, e.salary
FROM employees e
WHERE e.salary > (
  SELECT AVG(salary) FROM employees WHERE office_id = e.office_id
);
```

### Subquery in SELECT and FROM

```sql
USE sql_invoicing;

SELECT
  client_id,
  name,
  (SELECT SUM(invoice_total) FROM invoices i WHERE i.client_id = c.client_id) AS total_sales,
  (SELECT AVG(invoice_total) FROM invoices) AS average
FROM clients c;
```

A subquery in `FROM` (a *derived table*) must have an alias:

```sql
SELECT * FROM (
  SELECT client_id, SUM(invoice_total) AS total
  FROM invoices GROUP BY client_id
) AS totals
WHERE total > 500;
```

**Try it:** in `sakila`, find films that have never been rented. Hint: `film` → `inventory` → `rental`.

## Common Table Expressions (WITH)

A CTE names a subquery so the main query reads from top to bottom.

```sql
USE Chinook;
```

```sql
WITH customer_spend AS (
  SELECT CustomerId, SUM(Total) AS spent
  FROM Invoice
  GROUP BY CustomerId
)
SELECT c.FirstName, c.LastName, c.Country, cs.spent
FROM customer_spend cs
JOIN Customer c USING (CustomerId)
WHERE cs.spent > (SELECT AVG(spent) FROM customer_spend)
ORDER BY cs.spent DESC;
```

Several CTEs, where later ones can use earlier ones:

```sql
WITH
genre_sales AS (
  SELECT t.GenreId, SUM(il.UnitPrice * il.Quantity) AS revenue
  FROM InvoiceLine il JOIN Track t USING (TrackId)
  GROUP BY t.GenreId
),
total AS (
  SELECT SUM(revenue) AS all_revenue FROM genre_sales
)
SELECT g.Name, gs.revenue,
       ROUND(100 * gs.revenue / total.all_revenue, 1) AS pct
FROM genre_sales gs
JOIN Genre g USING (GenreId)
CROSS JOIN total
ORDER BY gs.revenue DESC;
```

## Recursive CTEs

A recursive CTE refers to itself. It's useful for hierarchies and for generating series.

The org chart, walking down from the top manager:

```sql
USE sql_hr;

WITH RECURSIVE org AS (
  SELECT employee_id, first_name, job_title, reports_to, 1 AS level
  FROM employees
  WHERE reports_to IS NULL
  UNION ALL
  SELECT e.employee_id, e.first_name, e.job_title, e.reports_to, org.level + 1
  FROM employees e
  JOIN org ON e.reports_to = org.employee_id
)
SELECT CONCAT(REPEAT('    ', level - 1), first_name) AS name, job_title, level
FROM org
ORDER BY level, first_name;
```

Generate a calendar, then fill the gaps. These are orders per month in 2018, including months with no orders:

```sql
USE sql_store;

WITH RECURSIVE months AS (
  SELECT DATE('2018-01-01') AS month_start
  UNION ALL
  SELECT month_start + INTERVAL 1 MONTH FROM months
  WHERE month_start < '2018-12-01'
)
SELECT DATE_FORMAT(m.month_start, '%Y-%m') AS month,
       COUNT(o.order_id) AS orders
FROM months m
LEFT JOIN orders o
  ON o.order_date >= m.month_start
 AND o.order_date <  m.month_start + INTERVAL 1 MONTH
GROUP BY m.month_start;
```

**Try it:** with a recursive CTE, list the numbers 1 to 10 and their squares.
