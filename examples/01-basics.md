# 1. Basics

Database: `sql_store`, a small shop with customers, orders and products.

```sql
USE sql_store;
```

## Selecting columns

All columns:

```sql
SELECT * FROM customers;
```

Only some columns, plus a calculated column with an alias (`AS`):

```sql
SELECT first_name, last_name, points, points * 0.1 AS discount_dollars
FROM customers;
```

Unique values only:

```sql
SELECT DISTINCT state FROM customers ORDER BY state;
```

**Try it:** list every product's name, its unit price, and the price after a 10% increase.

## Filtering with WHERE

Comparison operators: `=`, `<>`, `<`, `>`, `<=`, `>=`.

```sql
SELECT * FROM customers WHERE birth_date > '1990-01-01';
```

Combine conditions with `AND`, `OR` and `NOT`:

```sql
SELECT * FROM customers
WHERE birth_date > '1990-01-01' OR (points > 1000 AND state = 'VA');
```

`IN` is shorter than several `OR`s, and `BETWEEN` includes both ends:

```sql
SELECT * FROM customers WHERE state IN ('VA', 'FL', 'GA');

SELECT * FROM customers WHERE points BETWEEN 1000 AND 3000;
```

**Try it:** find the orders placed in 2018.

## Matching text

In `LIKE`, `%` matches any number of characters and `_` matches exactly one:

```sql
SELECT * FROM customers WHERE last_name LIKE 'b%';

SELECT * FROM customers WHERE last_name LIKE '_____y';
```

`REGEXP` is for more complex patterns:

```sql
SELECT * FROM customers WHERE last_name REGEXP 'field$|mac|rose';
```

**Try it:** find customers whose first name is ELKA or AMBUR, and customers whose last name ends in EY or ON.

## Missing values (NULL)

`NULL` means "unknown". You can't compare it with `=`; use `IS NULL` or `IS NOT NULL`:

```sql
SELECT * FROM customers WHERE phone IS NULL;

SELECT * FROM orders WHERE shipped_date IS NULL;
```

`IFNULL` / `COALESCE` replace `NULL` with a value:

```sql
SELECT order_id, COALESCE(shipper_id, 'Not assigned') AS shipper
FROM orders;
```

## Sorting and limiting

```sql
SELECT first_name, last_name, state, points
FROM customers
ORDER BY state, points DESC;
```

The top 3 customers by loyalty points:

```sql
SELECT * FROM customers ORDER BY points DESC LIMIT 3;
```

`LIMIT offset, count` gives paging. This is page 2, with 3 rows per page:

```sql
SELECT * FROM customers ORDER BY customer_id LIMIT 3, 3;
```

## Expressions and functions

`CONCAT` joins text, and `CASE` gives if/else logic:

```sql
SELECT
  CONCAT(first_name, ' ', last_name) AS customer,
  points,
  CASE
    WHEN points > 3000 THEN 'Gold'
    WHEN points >= 2000 THEN 'Silver'
    ELSE 'Bronze'
  END AS tier
FROM customers
ORDER BY points DESC;
```

Date functions:

```sql
SELECT
  order_id,
  order_date,
  YEAR(order_date) AS order_year,
  DATE_FORMAT(order_date, '%M %d, %Y') AS pretty_date,
  DATEDIFF(shipped_date, order_date) AS days_to_ship
FROM orders;
```

Rounding money:

```sql
SELECT name, unit_price, ROUND(unit_price * 1.07, 2) AS price_with_tax
FROM products;
```

**Try it:** show each customer's age in years today. Hint: `TIMESTAMPDIFF(YEAR, birth_date, CURDATE())`.
