WITH ranked AS (
  SELECT c.Country, c.CustomerId, SUM(i.Total) AS spent,
         RANK() OVER (PARTITION BY c.Country ORDER BY SUM(i.Total) DESC) AS rnk
  FROM Customer c JOIN Invoice i USING (CustomerId)
  GROUP BY c.Country, c.CustomerId
)
SELECT Country, CustomerId, spent FROM ranked WHERE rnk = 1;
