# 6. Changing data

Every example here runs inside a **transaction** and ends with `ROLLBACK`, so your data is left unchanged. To keep a change, use `COMMIT` instead of `ROLLBACK`. To undo everything later, run `make reset`.

> **In CloudBeaver:** CloudBeaver commits every statement automatically by default. Run each block as a script (`Alt+X`) so that `START TRANSACTION … ROLLBACK` runs together. You can also switch the toolbar to *Manual commit* mode.

```sql
USE sql_store;
```

## INSERT

One row, then reading back the id MySQL generated:

```sql
START TRANSACTION;

INSERT INTO customers (first_name, last_name, birth_date, address, city, state)
VALUES ('Ada', 'Lovelace', '1990-12-10', '1 Engine Street', 'Albany', 'NY');

SELECT LAST_INSERT_ID() AS new_customer_id;
SELECT * FROM customers WHERE customer_id = LAST_INSERT_ID();

ROLLBACK;
```

Several rows at once:

```sql
START TRANSACTION;

INSERT INTO shippers (name)
VALUES ('Shipper A'), ('Shipper B'), ('Shipper C');

SELECT * FROM shippers;

ROLLBACK;
```

A parent row and its child rows: an order with its items:

```sql
START TRANSACTION;

INSERT INTO orders (customer_id, order_date, status)
VALUES (1, CURDATE(), 1);

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (LAST_INSERT_ID(), 1, 2, 1.21),
       (LAST_INSERT_ID(), 2, 1, 4.65);

SELECT o.order_id, o.order_date, oi.product_id, oi.quantity
FROM orders o JOIN order_items oi USING (order_id)
WHERE o.order_date = CURDATE();

ROLLBACK;
```

Copying rows with `INSERT … SELECT` into a temporary table, which disappears when you disconnect:

```sql
CREATE TEMPORARY TABLE orders_archive LIKE orders;

INSERT INTO orders_archive
SELECT * FROM orders WHERE order_date < '2018-01-01';

SELECT * FROM orders_archive;

DROP TEMPORARY TABLE orders_archive;
```

## UPDATE

Always check the `WHERE` first by running it as a `SELECT`.

```sql
START TRANSACTION;

UPDATE customers
SET points = points + 50
WHERE birth_date < '1970-01-01';

SELECT first_name, birth_date, points FROM customers WHERE birth_date < '1970-01-01';

ROLLBACK;
```

Updating with a subquery. Here, a comment is added to every order from customers with more than 3000 points:

```sql
START TRANSACTION;

UPDATE orders
SET comments = 'Gold customer'
WHERE customer_id IN (SELECT customer_id FROM customers WHERE points > 3000);

SELECT order_id, customer_id, comments FROM orders WHERE comments = 'Gold customer';

ROLLBACK;
```

## DELETE

```sql
START TRANSACTION;

DELETE FROM order_item_notes WHERE note_id = 2;
SELECT * FROM order_item_notes;

ROLLBACK;
```

Foreign keys protect related data. This fails, because orders still refer to the customer:

```sql
START TRANSACTION;
-- ERROR 1451: Cannot delete or update a parent row: a foreign key constraint fails
-- DELETE FROM customers WHERE customer_id = 6;
ROLLBACK;
```

Uncomment the `DELETE` to see the error for yourself.

## Upsert: insert or update

`INSERT … ON DUPLICATE KEY UPDATE` updates the row if the key already exists:

```sql
START TRANSACTION;

INSERT INTO products (product_id, name, quantity_in_stock, unit_price)
VALUES (1, 'Foam Dinner Plate', 100, 1.25) AS new
ON DUPLICATE KEY UPDATE
  quantity_in_stock = new.quantity_in_stock,
  unit_price        = new.unit_price;

SELECT * FROM products WHERE product_id = 1;

ROLLBACK;
```

## Proving the rollbacks worked

After the blocks above, the data is unchanged:

```sql
SELECT COUNT(*) AS customers FROM customers;   -- 10
SELECT COUNT(*) AS shippers  FROM shippers;    -- 5
SELECT COUNT(*) AS orders    FROM orders;      -- 10
```

**Try it:** in a transaction, raise the price of every product with fewer than 20 in stock by 10%, check the result, then roll back.
