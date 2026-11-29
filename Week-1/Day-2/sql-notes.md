# Day 2 - SQL

Lesson: relational databases and SQL.

I made dealers, cars and inspections tables in Postgres 17 and filled them with 1,000 dealers, 500,000 cars and 500,000 inspections. Then I wrote these ten queries.

## Queries

See some cars:

```sql
SELECT * FROM cars LIMIT 5;
```

Only Toyotas:

```sql
SELECT id, make, model, price_cents FROM cars WHERE make = 'Toyota' LIMIT 5;
```

5 cheapest available cars. The cheapest was 500,003.

```sql
SELECT id, make, model, price_cents FROM cars WHERE status = 'available' ORDER BY price_cents LIMIT 5;
```

How many cars. 500,000.

```sql
SELECT COUNT(*) FROM cars;
```

Sold vs available. 350,440 available and 149,560 sold.

```sql
SELECT status, COUNT(*) FROM cars GROUP BY status;
```

Average price per make. Prices are stored in cents, so I divide by 100. Every make came out around 2.75 million.

```sql
SELECT make, ROUND(AVG(price_cents) / 100) AS avg_price FROM cars GROUP BY make;
```

Each car with its dealer's name (inner join):

```sql
SELECT cars.id, cars.model, dealers.name FROM cars JOIN dealers ON dealers.id = cars.dealer_id LIMIT 5;
```

Dealers with no cars (left join). Found 10. An inner join would just drop them.

```sql
SELECT dealers.id, dealers.name FROM dealers LEFT JOIN cars ON cars.dealer_id = dealers.id WHERE cars.id IS NULL;
```

Cars not sold yet. 350,440. You have to use IS NULL here, because = NULL never matches anything.

```sql
SELECT COUNT(*) FROM cars WHERE sold_at IS NULL;
```

Dealers with more than 560 cars. Got 5, and the biggest had 590. WHERE filters rows, HAVING filters the groups.

```sql
SELECT dealer_id, COUNT(*) FROM cars GROUP BY dealer_id HAVING COUNT(*) > 560;
```

## EXPLAIN ANALYZE and indexes

Postgres doesn't add an index on foreign keys by itself, so cars.dealer_id had none at first. I ran two queries before and after adding these:

```sql
CREATE INDEX index_cars_on_dealer_id ON cars (dealer_id);
CREATE INDEX index_cars_on_dealer_id_and_status ON cars (dealer_id, status);
```

Before the index, both queries did a full table scan.

WHERE dealer_id = 7 took 45.57 ms and threw away 166,499 rows per worker.

![Before index, dealer 7](images/before-dealer-7.webp)

WHERE dealer_id = 7 AND status = 'available' took 31.78 ms.

![Before index, available cars of dealer 7](images/before-dealer-7-available.webp)

After the index, both used an index scan.

WHERE dealer_id = 7 went down to 5.03 ms. It went straight to the 503 matching cars.

![After index, dealer 7](images/after-dealer-7.webp)

WHERE dealer_id = 7 AND status = 'available' went down to 7.39 ms. It found exactly the 359 available cars without throwing any away.

![After index, available cars of dealer 7](images/after-dealer-7-available.webp)
