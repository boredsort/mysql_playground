# 3. Aggregation

Aggregate functions turn many rows into one value: `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`.

## Summary of a whole table

```sql
USE sql_invoicing;
```

```sql
SELECT
  COUNT(*)              AS invoices,
  COUNT(payment_date)   AS paid_invoices,
  SUM(invoice_total)    AS total_billed,
  ROUND(AVG(invoice_total), 2) AS average_invoice,
  MIN(invoice_date)     AS first_invoice,
  MAX(invoice_date)     AS last_invoice
FROM invoices;
```

`COUNT(*)` counts rows. `COUNT(column)` skips `NULL`s, so `paid_invoices` is smaller.

## GROUP BY

One summary row per group. Here, total billed per client:

```sql
SELECT c.name, COUNT(*) AS invoices, SUM(i.invoice_total) AS total
FROM invoices i
JOIN clients c USING (client_id)
GROUP BY c.name
ORDER BY total DESC;
```

Grouping by more than one column:

```sql
SELECT c.state, c.city, SUM(i.invoice_total) AS total
FROM invoices i
JOIN clients c USING (client_id)
GROUP BY c.state, c.city;
```

## HAVING

`WHERE` filters rows *before* grouping, and `HAVING` filters groups *after* it.

Clients with more than 5 invoices and over $500 billed:

```sql
SELECT client_id, COUNT(*) AS invoices, SUM(invoice_total) AS total
FROM invoices
GROUP BY client_id
HAVING invoices > 5 AND total > 500;
```

## WITH ROLLUP

Adds subtotal and grand total rows:

```sql
SELECT pm.name AS method, SUM(p.amount) AS total
FROM payments p
JOIN payment_methods pm ON p.payment_method = pm.payment_method_id
GROUP BY pm.name WITH ROLLUP;
```

The row with `NULL` as the method is the grand total.

**Try it:** show the total payments per client per payment method, with subtotals.

## Bigger data: Chinook music store

```sql
USE Chinook;
```

Revenue per country, top 10:

```sql
SELECT BillingCountry, COUNT(*) AS invoices, SUM(Total) AS revenue
FROM Invoice
GROUP BY BillingCountry
ORDER BY revenue DESC
LIMIT 10;
```

Revenue per year:

```sql
SELECT YEAR(InvoiceDate) AS year, SUM(Total) AS revenue
FROM Invoice
GROUP BY year
ORDER BY year;
```

Best-selling genres:

```sql
SELECT g.Name AS genre, SUM(il.Quantity) AS tracks_sold
FROM InvoiceLine il
JOIN Track t USING (TrackId)
JOIN Genre g USING (GenreId)
GROUP BY g.Name
ORDER BY tracks_sold DESC
LIMIT 5;
```

`GROUP_CONCAT` collects a group's values into one string:

```sql
SELECT ar.Name AS artist, COUNT(*) AS albums,
       GROUP_CONCAT(al.Title ORDER BY al.Title SEPARATOR ' | ') AS titles
FROM Album al
JOIN Artist ar USING (ArtistId)
GROUP BY ar.Name
HAVING albums >= 5
ORDER BY albums DESC;
```

**Try it:** find the average track length in minutes per genre, and show only genres averaging over 5 minutes.
