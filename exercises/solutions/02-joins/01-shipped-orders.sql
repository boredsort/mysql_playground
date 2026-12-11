SELECT o.order_id, s.name
FROM orders o
JOIN shippers s ON o.shipper_id = s.shipper_id;
