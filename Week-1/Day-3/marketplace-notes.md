# Day 3 - Data modelling, constraints and transactions

Today I made the tables for a car marketplace in Postgres and then tried two buyers accepting the same offer at the same time.

## My tables

- A dealer has many cars. A car belongs to one dealer.
- A car has many inspections. An inspection belongs to one car.
- A car has many offers. An offer belongs to one car.
- A buyer can accept many offers. An offer is accepted by one buyer.
- A car has many features and a feature can be on many cars. For this I needed an extra table in the middle called car_features.

I kept money as cents (whole numbers) because the lesson said floats can give wrong totals.

```sql
CREATE TABLE dealers (
  id         bigserial PRIMARY KEY,
  name       varchar NOT NULL,
  phone      varchar NOT NULL,
  city       varchar NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE buyers (
  id    bigserial PRIMARY KEY,
  name  varchar NOT NULL,
  email varchar NOT NULL UNIQUE
);

CREATE TABLE cars (
  id          bigserial PRIMARY KEY,
  dealer_id   bigint NOT NULL REFERENCES dealers (id),
  vin         varchar(17) NOT NULL UNIQUE CHECK (length(vin) = 17),
  make        varchar NOT NULL,
  model       varchar NOT NULL,
  year        integer NOT NULL CHECK (year BETWEEN 1900 AND 2100),
  price_cents bigint NOT NULL CHECK (price_cents >= 0),
  status      varchar NOT NULL DEFAULT 'available' CHECK (status IN ('available', 'sold'))
);

CREATE TABLE features (
  id   bigserial PRIMARY KEY,
  name varchar NOT NULL UNIQUE
);

CREATE TABLE car_features (
  car_id     bigint NOT NULL REFERENCES cars (id) ON DELETE CASCADE,
  feature_id bigint NOT NULL REFERENCES features (id),
  PRIMARY KEY (car_id, feature_id)
);

CREATE TABLE inspections (
  id           bigserial PRIMARY KEY,
  car_id       bigint NOT NULL REFERENCES cars (id),
  result       varchar NOT NULL CHECK (result IN ('pass', 'fail')),
  score        integer NOT NULL CHECK (score BETWEEN 0 AND 100),
  inspected_at timestamptz NOT NULL
);

CREATE TABLE offers (
  id                   bigserial PRIMARY KEY,
  car_id               bigint NOT NULL REFERENCES cars (id),
  amount_cents         bigint NOT NULL CHECK (amount_cents > 0),
  status               varchar NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'accepted')),
  accepted_by_buyer_id bigint REFERENCES buyers (id)
);

CREATE INDEX ON cars (dealer_id);
CREATE INDEX ON inspections (car_id);
CREATE INDEX ON offers (car_id);
```

I tried putting in some wrong data, like a VIN that was too short and a car with a dealer that doesn't exist, and Postgres gave an error each time. So the constraints work.

## Two buyers, one offer

I opened two psql windows. In both, the buyer checks if the offer is still open and then accepts it.

### First try, no lock

```sql
BEGIN;
SELECT status FROM offers WHERE id = 1;
UPDATE offers SET status = 'accepted', accepted_by_buyer_id = 1 WHERE id = 1;
COMMIT;
```

What happened:

```
buyer 1: sees open
buyer 2: sees open
buyer 1: updates
buyer 2: tries to update, has to wait
buyer 1: commits
buyer 2: update goes through, commits
```

At the end the offer belonged to buyer 2. But both buyers were told they got it. Buyer 1 just lost it and there was no error. This surprised me.

### Second try, with FOR UPDATE

```sql
BEGIN;
SELECT status FROM offers WHERE id = 1 FOR UPDATE;
UPDATE offers SET status = 'accepted', accepted_by_buyer_id = 1 WHERE id = 1;
COMMIT;
```

What happened:

```
buyer 1: sees open (and locks the row)
buyer 2: tries to read, has to wait
buyer 1: updates and commits
buyer 2: now sees accepted, so it stops
```

This time only buyer 1 got the offer. Buyer 2 would get a "sorry, already taken" message.

## What I learned

FOR UPDATE locks the row when you read it, so the second person has to wait until the first one is done. Without it, both can read "open" at the same time and both think they won.
