SELECT order_id, order_date
FROM orders
WHERE order_date >= '2018-01-01' AND order_date < '2019-01-01'
ORDER BY order_date;
