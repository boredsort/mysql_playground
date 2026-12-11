SELECT CustomerId, InvoiceId,
       ROW_NUMBER() OVER (PARTITION BY CustomerId ORDER BY InvoiceDate, InvoiceId) AS nth
FROM Invoice;
