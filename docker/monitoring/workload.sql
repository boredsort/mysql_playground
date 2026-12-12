SELECT c.first_name, c.last_name, COUNT(*) AS rentals FROM customer c JOIN rental r USING (customer_id) GROUP BY c.customer_id ORDER BY rentals DESC LIMIT 10;
SELECT f.title, COUNT(*) AS times_rented FROM film f JOIN inventory i USING (film_id) JOIN rental r USING (inventory_id) GROUP BY f.film_id ORDER BY times_rented DESC LIMIT 10;
SELECT * FROM film WHERE description LIKE '%Robot%';
SELECT cat.name, SUM(p.amount) AS revenue FROM payment p JOIN rental r USING (rental_id) JOIN inventory i USING (inventory_id) JOIN film_category fc USING (film_id) JOIN category cat USING (category_id) GROUP BY cat.name;
SELECT * FROM rental WHERE rental_id = 1000;
SELECT * FROM customer WHERE email = 'MARY.SMITH@sakilacustomer.org';
SELECT DATE(payment_date) AS day, SUM(amount) FROM payment GROUP BY day ORDER BY day DESC LIMIT 7;
