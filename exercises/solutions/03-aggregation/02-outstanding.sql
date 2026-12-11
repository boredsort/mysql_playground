SELECT client_id, SUM(invoice_total - payment_total) AS balance
FROM invoices
GROUP BY client_id
HAVING balance > 500;
