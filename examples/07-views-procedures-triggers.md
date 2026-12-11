# 7. Views, stored procedures and triggers

## Using what Sakila already has

`sakila` comes with views, procedures, functions and triggers.

```sql
USE sakila;
```

List the views:

```sql
SHOW FULL TABLES WHERE Table_type = 'VIEW';
```

A view is used like a table:

```sql
SELECT * FROM sales_by_film_category;

SELECT * FROM customer_list WHERE country = 'Canada';
```

List the procedures and functions:

```sql
SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_schema = 'sakila';
```

Calling a procedure with an `OUT` parameter. Here, how many copies of film 1 are in stock at store 1:

```sql
CALL film_in_stock(1, 1, @copies);
SELECT @copies AS copies_in_stock;
```

Calling a function inside a query:

```sql
SELECT customer_id, first_name, last_name,
       get_customer_balance(customer_id, NOW()) AS balance
FROM customer
ORDER BY balance DESC
LIMIT 5;
```

List the triggers:

```sql
SHOW TRIGGERS;
```

See how any of these objects is defined:

```sql
SHOW CREATE VIEW sales_by_store;
SHOW CREATE PROCEDURE film_in_stock;
```

## Writing your own

The examples below work in a separate `scratch` database and clean up after themselves.

```sql
CREATE DATABASE IF NOT EXISTS scratch;
USE scratch;
```

### Views

A view saves a query under a name. It stores no data and always shows current results:

```sql
CREATE OR REPLACE VIEW client_balances AS
SELECT c.client_id, c.name,
       SUM(i.invoice_total - i.payment_total) AS balance
FROM sql_invoicing.clients c
JOIN sql_invoicing.invoices i USING (client_id)
GROUP BY c.client_id, c.name;

SELECT * FROM client_balances ORDER BY balance DESC;
```

### Stored procedures

A procedure body contains `;`, so the statement delimiter has to change while it is defined.
- In the `mysql` shell (`make shell`), `DELIMITER $$` is required.
- In CloudBeaver, select the whole `CREATE PROCEDURE … END` block and run it with `Ctrl+Enter` (you can leave the `DELIMITER` lines out).

```sql
DELIMITER $$

CREATE PROCEDURE invoices_by_client(IN p_client_id INT)
BEGIN
  IF p_client_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'client id is required';
  END IF;

  SELECT invoice_id, number, invoice_total, payment_total,
         invoice_total - payment_total AS balance
  FROM sql_invoicing.invoices
  WHERE client_id = p_client_id;
END$$

DELIMITER ;
```

```sql
CALL invoices_by_client(5);
```

### Functions

A function returns one value and can be used inside queries:

```sql
DELIMITER $$

CREATE FUNCTION risk_factor(p_client_id INT)
RETURNS DECIMAL(9,2)
READS SQL DATA
BEGIN
  DECLARE total DECIMAL(9,2);
  DECLARE n INT;
  SELECT SUM(invoice_total), COUNT(*) INTO total, n
  FROM sql_invoicing.invoices WHERE client_id = p_client_id;
  RETURN IFNULL(ROUND(total / n * 5, 2), 0);
END$$

DELIMITER ;
```

```sql
SELECT client_id, name, risk_factor(client_id) AS risk
FROM sql_invoicing.clients;
```

### Triggers

A trigger runs automatically when rows are inserted, updated or deleted. Here, every price change is written to an audit table:

```sql
CREATE TABLE products (
  product_id INT PRIMARY KEY,
  name       VARCHAR(50),
  price      DECIMAL(6,2)
);

CREATE TABLE price_audit (
  product_id INT,
  old_price  DECIMAL(6,2),
  new_price  DECIMAL(6,2),
  changed_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

DELIMITER $$

CREATE TRIGGER products_price_change
AFTER UPDATE ON products
FOR EACH ROW
BEGIN
  IF NEW.price <> OLD.price THEN
    INSERT INTO price_audit (product_id, old_price, new_price)
    VALUES (OLD.product_id, OLD.price, NEW.price);
  END IF;
END$$

DELIMITER ;
```

```sql
INSERT INTO products VALUES (1, 'Coffee', 3.50), (2, 'Tea', 2.00);
UPDATE products SET price = price * 1.10;
UPDATE products SET name = 'Green Tea' WHERE product_id = 2;   -- no price change, so no audit row

SELECT * FROM price_audit;
```

### Clean up

```sql
DROP DATABASE scratch;
```

**Try it:** in `scratch`, write a procedure `customers_in_state(state)` that returns `sql_store` customers from the given state, sorted by points.
