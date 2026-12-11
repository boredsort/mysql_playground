# 5. Window functions

A window function calculates across related rows *without* merging them into one, as `GROUP BY` would. The `OVER (...)` clause defines the "window":
- `PARTITION BY` splits the rows into groups.
- `ORDER BY` sets the order inside each group.

```sql
USE Chinook;
```

## Numbering and ranking

Number each customer's invoices from first to last:

```sql
SELECT CustomerId, InvoiceId, InvoiceDate, Total,
       ROW_NUMBER() OVER (PARTITION BY CustomerId ORDER BY InvoiceDate) AS nth_purchase
FROM Invoice
ORDER BY CustomerId, nth_purchase
LIMIT 15;
```

`ROW_NUMBER`, `RANK` and `DENSE_RANK` treat ties differently:

```sql
SELECT BillingCountry, SUM(Total) AS revenue,
       ROW_NUMBER() OVER w AS row_num,
       RANK()       OVER w AS rnk,
       DENSE_RANK() OVER w AS dense_rnk
FROM Invoice
GROUP BY BillingCountry
WINDOW w AS (ORDER BY SUM(Total) DESC);
```

## Top N per group

This is a classic interview question. Here, the 3 best-selling tracks in each genre:

```sql
WITH track_sales AS (
  SELECT g.Name AS genre, t.Name AS track, SUM(il.Quantity) AS sold,
         ROW_NUMBER() OVER (PARTITION BY g.GenreId
                            ORDER BY SUM(il.Quantity) DESC, t.Name) AS rn
  FROM InvoiceLine il
  JOIN Track t USING (TrackId)
  JOIN Genre g USING (GenreId)
  GROUP BY g.GenreId, g.Name, t.TrackId, t.Name
)
SELECT genre, track, sold
FROM track_sales
WHERE rn <= 3
ORDER BY genre, rn;
```

The best customer in each country:

```sql
WITH ranked AS (
  SELECT c.Country, CONCAT(c.FirstName, ' ', c.LastName) AS customer,
         SUM(i.Total) AS spent,
         RANK() OVER (PARTITION BY c.Country ORDER BY SUM(i.Total) DESC) AS rnk
  FROM Customer c JOIN Invoice i USING (CustomerId)
  GROUP BY c.Country, c.CustomerId, customer
)
SELECT Country, customer, spent FROM ranked WHERE rnk = 1 ORDER BY spent DESC;
```

## Running totals and moving averages

Monthly revenue, with a running total and a 3-month moving average:

```sql
WITH monthly AS (
  SELECT DATE_FORMAT(InvoiceDate, '%Y-%m') AS month, SUM(Total) AS revenue
  FROM Invoice
  GROUP BY month
)
SELECT month, revenue,
       SUM(revenue) OVER (ORDER BY month) AS running_total,
       ROUND(AVG(revenue) OVER (ORDER BY month
             ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS moving_avg_3m
FROM monthly
ORDER BY month
LIMIT 12;
```

## Comparing with previous and next rows

`LAG` looks back and `LEAD` looks forward. Here is the change in revenue from the year before:

```sql
WITH yearly AS (
  SELECT YEAR(InvoiceDate) AS year, SUM(Total) AS revenue
  FROM Invoice GROUP BY year
)
SELECT year, revenue,
       LAG(revenue) OVER (ORDER BY year) AS prev_year,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY year))
             / LAG(revenue) OVER (ORDER BY year), 1) AS growth_pct
FROM yearly;
```

## Share of the total and buckets

Each genre's share of revenue, plus quartiles of customers by spend:

```sql
SELECT g.Name, SUM(il.UnitPrice * il.Quantity) AS revenue,
       ROUND(100 * SUM(il.UnitPrice * il.Quantity)
             / SUM(SUM(il.UnitPrice * il.Quantity)) OVER (), 1) AS pct_of_total
FROM InvoiceLine il JOIN Track t USING (TrackId) JOIN Genre g USING (GenreId)
GROUP BY g.Name
ORDER BY revenue DESC
LIMIT 5;
```

```sql
SELECT CustomerId, SUM(Total) AS spent,
       NTILE(4) OVER (ORDER BY SUM(Total) DESC) AS quartile
FROM Invoice
GROUP BY CustomerId
ORDER BY spent DESC
LIMIT 10;
```

## On large data: the employees database

> Requires `make load d=employees`.

```sql
USE employees;
```

One employee's salary history, with each raise:

```sql
SELECT emp_no, from_date, salary,
       salary - LAG(salary) OVER (ORDER BY from_date) AS raise,
       ROUND(100 * (salary / LAG(salary) OVER (ORDER BY from_date) - 1), 1) AS raise_pct
FROM salaries
WHERE emp_no = 10001;
```

The 3 best-paid current employees in each department:

```sql
WITH current_pay AS (
  SELECT d.dept_name, e.first_name, e.last_name, s.salary,
         ROW_NUMBER() OVER (PARTITION BY d.dept_no ORDER BY s.salary DESC) AS rn
  FROM salaries s
  JOIN dept_emp de   ON de.emp_no = s.emp_no AND de.to_date = '9999-01-01'
  JOIN departments d ON d.dept_no = de.dept_no
  JOIN employees e   ON e.emp_no = s.emp_no
  WHERE s.to_date = '9999-01-01'
)
SELECT dept_name, first_name, last_name, salary
FROM current_pay WHERE rn <= 3
ORDER BY dept_name, rn;
```

**Try it:** for each Chinook customer, show the number of days between each purchase and their previous one.
