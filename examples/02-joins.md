# 2. Joins

Joins combine rows from several tables using the columns that link them, usually a foreign key.

## Inner join

```sql
USE sql_store;
```

Only rows with a match on both sides:

```sql
SELECT o.order_id, o.order_date, c.first_name, c.last_name
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id;
```

More than two tables: each order with its customer and status name:

```sql
SELECT o.order_id, o.order_date, c.first_name, os.name AS status
FROM orders o
JOIN customers c       ON o.customer_id = c.customer_id
JOIN order_statuses os ON o.status = os.order_status_id;
```

Order lines with product names and line totals:

```sql
SELECT oi.order_id, p.name, oi.quantity, oi.unit_price,
       oi.quantity * oi.unit_price AS line_total
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
ORDER BY oi.order_id;
```

When both tables use the same column name, `USING` is shorter:

```sql
SELECT o.order_id, c.first_name
FROM orders o
JOIN customers c USING (customer_id);
```

Joining on two columns: notes belong to a specific (order, product) pair:

```sql
SELECT oi.order_id, oi.product_id, n.note
FROM order_items oi
JOIN order_item_notes n
  ON n.order_Id = oi.order_id AND n.product_id = oi.product_id;
```

**Try it:** list each order with the shipper's name, for shipped orders only.

## Outer joins

A `LEFT JOIN` keeps every row from the left table, even with no match. The missing side becomes `NULL`.

Every customer, with their orders if they have any:

```sql
SELECT c.customer_id, c.first_name, o.order_id
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
ORDER BY c.customer_id;
```

Finding rows with **no** match: products that have never been ordered:

```sql
SELECT p.product_id, p.name
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
WHERE oi.order_id IS NULL;
```

**Try it:** list all orders with the shipper's name, showing orders that haven't shipped yet too.

## Self join

```sql
USE sql_hr;
```

A table joined to itself. Each employee with their manager:

```sql
SELECT e.employee_id, e.first_name, e.job_title,
       m.first_name AS manager
FROM employees e
LEFT JOIN employees m ON e.reports_to = m.employee_id;
```

## Joining across databases

Prefix a table with its database name:

```sql
SELECT oi.order_id, p.name, p.quantity_in_stock
FROM sql_store.order_items oi
JOIN sql_inventory.products p ON oi.product_id = p.product_id;
```

## A bigger join

```sql
USE sql_invoicing;
```

Payments with the client, invoice number and payment method:

```sql
SELECT p.date, c.name AS client, i.number AS invoice,
       p.amount, pm.name AS method
FROM payments p
JOIN clients c          ON p.client_id = c.client_id
JOIN invoices i         ON p.invoice_id = i.invoice_id
JOIN payment_methods pm ON p.payment_method = pm.payment_method_id;
```

## Cross join

Every combination of two tables. Useful for building grids, but the result grows quickly:

```sql
USE sql_store;

SELECT s.name AS shipper, p.name AS product
FROM shippers s
CROSS JOIN products p
ORDER BY s.name
LIMIT 10;
```

## UNION

Stack the results of several queries. They must have the same number of columns:

```sql
SELECT customer_id, first_name, points, 'Bronze' AS tier
FROM customers WHERE points < 2000
UNION
SELECT customer_id, first_name, points, 'Silver'
FROM customers WHERE points BETWEEN 2000 AND 3000
UNION
SELECT customer_id, first_name, points, 'Gold'
FROM customers WHERE points > 3000
ORDER BY points;
```

`UNION` removes duplicate rows. `UNION ALL` keeps them, and is faster.

**Try it:** in `sql_store`, show one list of every person's name and type: customers labelled `'customer'`, and shippers labelled `'shipper'`.
