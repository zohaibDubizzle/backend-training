EXPLAIN ANALYZE
SELECT COUNT(*) FROM cars
WHERE status = 'available' AND make = 'Toyota' AND price_cents <= 1000000;

EXPLAIN ANALYZE
SELECT * FROM cars
WHERE status = 'available' AND make = 'Toyota' AND price_cents <= 1000000
ORDER BY id LIMIT 10;
