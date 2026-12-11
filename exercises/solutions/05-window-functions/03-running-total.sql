SELECT YEAR(InvoiceDate) AS year, SUM(Total) AS revenue,
       SUM(SUM(Total)) OVER (ORDER BY YEAR(InvoiceDate)) AS running_total
FROM Invoice
GROUP BY YEAR(InvoiceDate)
ORDER BY year;
