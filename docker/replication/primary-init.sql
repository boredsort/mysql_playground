-- Runs once on the primary's first start.

-- The account the replica uses to read the primary's binary log
CREATE USER 'repl'@'%' IDENTIFIED WITH mysql_native_password BY 'repl';
GRANT REPLICATION SLAVE ON *.* TO 'repl'@'%';

-- Something to replicate
CREATE DATABASE shop;
CREATE TABLE shop.orders (
  order_id   INT AUTO_INCREMENT PRIMARY KEY,
  customer   VARCHAR(50) NOT NULL,
  amount     DECIMAL(8,2) NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
INSERT INTO shop.orders (customer, amount) VALUES ('Ada', 19.99), ('Grace', 42.00), ('Linus', 7.50);
