SELECT f.title
FROM film f
WHERE NOT EXISTS (
  SELECT 1 FROM inventory i
  JOIN rental r ON r.inventory_id = i.inventory_id
  WHERE i.film_id = f.film_id
);
