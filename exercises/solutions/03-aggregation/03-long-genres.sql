SELECT g.Name, ROUND(AVG(t.Milliseconds) / 60000, 2) AS avg_minutes
FROM Track t
JOIN Genre g USING (GenreId)
GROUP BY g.GenreId, g.Name
HAVING AVG(t.Milliseconds) / 60000 > 5;
