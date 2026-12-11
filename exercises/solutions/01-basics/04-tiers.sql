SELECT customer_id,
       CASE WHEN points > 3000 THEN 'Gold'
            WHEN points >= 2000 THEN 'Silver'
            ELSE 'Bronze' END AS tier
FROM customers;
