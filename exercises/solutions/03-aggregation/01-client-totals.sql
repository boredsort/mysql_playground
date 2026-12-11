SELECT c.name, COUNT(*) AS invoices, SUM(i.invoice_total) AS total
FROM invoices i
JOIN clients c USING (client_id)
GROUP BY c.client_id, c.name;
