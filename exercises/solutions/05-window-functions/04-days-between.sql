SELECT CustomerId, InvoiceId,
       DATEDIFF(InvoiceDate, LAG(InvoiceDate) OVER (PARTITION BY CustomerId ORDER BY InvoiceDate, InvoiceId)) AS days_since_previous
FROM Invoice;
