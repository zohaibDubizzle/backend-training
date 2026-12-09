# AutoCare — Vehicle Service & Repair Management System
**Database Schema Design Assignment (MySQL)**

## 1. Entity-Relationship Diagram (ERD)

![AutoCare Entity-Relationship Diagram](erd.png)

## 2. Normalization (Up to 3NF)

* **First Normal Form (1NF):** Every column holds a single atomic value (no comma-separated lists of services or parts inside one job row) and each table has a primary key.
* **Second Normal Form (2NF):** In junction tables (`job_service` and `job_part`), every non-key attribute depends on the full composite primary key `(job_id, service_id)` or `(job_id, part_id)`, not on just one part of it.
* **Third Normal Form (3NF):** Non-key attributes depend only on their own table's primary key. For example, customer phone numbers are kept in `customer` rather than repeated in `vehicle` or `service_job`, and branch addresses stay in `branch`.
* **Historical Price Snapshot:** `charged_price` in `job_service` and `unit_price` in `job_part` copy the price at the time of the job. This is an intentional snapshot so later catalogue price updates do not change past invoices.

## 3. Data Dictionary

Below is the column structure, keys, and constraints for each table:

### Table: customer
* `customer_id` — INT, PK, AUTO_INCREMENT, NOT NULL
* `full_name` — VARCHAR(100), NOT NULL
* `phone` — VARCHAR(20), NOT NULL, UNIQUE (identifies customers without duplicate accounts)
* `email` — VARCHAR(100), NULL, UNIQUE
* `created_at` — TIMESTAMP, NOT NULL, DEFAULT CURRENT_TIMESTAMP

### Table: vehicle
* `vehicle_id` — INT, PK, AUTO_INCREMENT, NOT NULL
* `customer_id` — INT, FK -> customer(customer_id), NOT NULL
* `registration_no` — VARCHAR(20), NOT NULL, UNIQUE (each vehicle has a unique plate number)
* `make` — VARCHAR(50), NOT NULL
* `model` — VARCHAR(50), NOT NULL
* `manufacture_year` — YEAR, NOT NULL

### Table: branch
* `branch_id` — INT, PK, AUTO_INCREMENT, NOT NULL
* `branch_name` — VARCHAR(100), NOT NULL, UNIQUE
* `address` — VARCHAR(255), NOT NULL

### Table: technician
* `technician_id` — INT, PK, AUTO_INCREMENT, NOT NULL
* `branch_id` — INT, FK -> branch(branch_id), NOT NULL
* `full_name` — VARCHAR(100), NOT NULL
* `phone` — VARCHAR(20), NOT NULL, UNIQUE

### Table: booking
* `booking_id` — INT, PK, AUTO_INCREMENT, NOT NULL
* `customer_id` — INT, FK -> customer(customer_id), NOT NULL
* `vehicle_id` — INT, FK -> vehicle(vehicle_id), NOT NULL
* `branch_id` — INT, FK -> branch(branch_id), NOT NULL
* `scheduled_at` — DATETIME, NOT NULL
* `status` — ENUM('scheduled','cancelled','attended'), NOT NULL, DEFAULT 'scheduled'

### Table: service_job
* `job_id` — INT, PK, AUTO_INCREMENT, NOT NULL
* `vehicle_id` — INT, FK -> vehicle(vehicle_id), NOT NULL (required even for walk-ins)
* `branch_id` — INT, FK -> branch(branch_id), NOT NULL
* `booking_id` — INT, FK -> booking(booking_id), NULL, UNIQUE (allows walk-ins when NULL and ensures at most one job per booking)
* `status` — ENUM('open','in_progress','completed','cancelled'), NOT NULL, DEFAULT 'open'
* `opened_at` — DATETIME, NOT NULL, DEFAULT CURRENT_TIMESTAMP
* `completed_at` — DATETIME, NULL

### Table: service_catalogue
* `service_id` — INT, PK, AUTO_INCREMENT, NOT NULL
* `service_code` — VARCHAR(20), NOT NULL, UNIQUE
* `service_name` — VARCHAR(100), NOT NULL
* `standard_price` — DECIMAL(10,2), NOT NULL, CHECK (standard_price >= 0)

### Table: job_service
* `job_id` — INT, PK, FK -> service_job(job_id), NOT NULL
* `service_id` — INT, PK, FK -> service_catalogue(service_id), NOT NULL
* `technician_id` — INT, FK -> technician(technician_id), NULL
* `charged_price` — DECIMAL(10,2), NOT NULL, CHECK (charged_price >= 0)

### Table: part_catalogue
* `part_id` — INT, PK, AUTO_INCREMENT, NOT NULL
* `part_code` — VARCHAR(20), NOT NULL, UNIQUE
* `part_name` — VARCHAR(100), NOT NULL
* `current_price` — DECIMAL(10,2), NOT NULL, CHECK (current_price >= 0)

### Table: job_part
* `job_id` — INT, PK, FK -> service_job(job_id), NOT NULL
* `part_id` — INT, PK, FK -> part_catalogue(part_id), NOT NULL
* `quantity` — INT, NOT NULL, CHECK (quantity > 0)
* `unit_price` — DECIMAL(10,2), NOT NULL, CHECK (unit_price >= 0)

### Table: invoice
* `invoice_id` — INT, PK, AUTO_INCREMENT, NOT NULL
* `job_id` — INT, FK -> service_job(job_id), NOT NULL, UNIQUE (enforces 1:1 between job and invoice)
* `issued_at` — DATETIME, NOT NULL, DEFAULT CURRENT_TIMESTAMP
* `total_amount` — DECIMAL(10,2), NOT NULL, CHECK (total_amount >= 0)
* `status` — ENUM('unpaid','partially_paid','paid'), NOT NULL, DEFAULT 'unpaid'

### Table: payment
* `payment_id` — INT, PK, AUTO_INCREMENT, NOT NULL
* `invoice_id` — INT, FK -> invoice(invoice_id), NOT NULL
* `amount` — DECIMAL(10,2), NOT NULL, CHECK (amount > 0)
* `payment_date` — DATETIME, NOT NULL, DEFAULT CURRENT_TIMESTAMP
* `method` — ENUM('cash','card','bank_transfer'), NOT NULL

## 4. MySQL Schema (CREATE TABLE)

Why these constraints are used: `FOREIGN KEY` rules with `ON DELETE RESTRICT` prevent deleting customers, vehicles, or invoiced jobs that have historical records. `CHECK` constraints block negative prices and zero quantities directly in MySQL.

```sql
CREATE DATABASE IF NOT EXISTS autocare_db;
USE autocare_db;

CREATE TABLE customer (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    email VARCHAR(100) UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE vehicle (
    vehicle_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    registration_no VARCHAR(20) NOT NULL UNIQUE,
    make VARCHAR(50) NOT NULL,
    model VARCHAR(50) NOT NULL,
    manufacture_year YEAR NOT NULL,
    CONSTRAINT fk_vehicle_customer FOREIGN KEY (customer_id)
        REFERENCES customer(customer_id) ON DELETE RESTRICT
);

CREATE TABLE branch (
    branch_id INT AUTO_INCREMENT PRIMARY KEY,
    branch_name VARCHAR(100) NOT NULL UNIQUE,
    address VARCHAR(255) NOT NULL
);

CREATE TABLE technician (
    technician_id INT AUTO_INCREMENT PRIMARY KEY,
    branch_id INT NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    CONSTRAINT fk_tech_branch FOREIGN KEY (branch_id)
        REFERENCES branch(branch_id) ON DELETE RESTRICT
);

CREATE TABLE booking (
    booking_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    vehicle_id INT NOT NULL,
    branch_id INT NOT NULL,
    scheduled_at DATETIME NOT NULL,
    status ENUM('scheduled', 'cancelled', 'attended') NOT NULL DEFAULT 'scheduled',
    CONSTRAINT fk_booking_customer FOREIGN KEY (customer_id)
        REFERENCES customer(customer_id) ON DELETE RESTRICT,
    CONSTRAINT fk_booking_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicle(vehicle_id) ON DELETE RESTRICT,
    CONSTRAINT fk_booking_branch FOREIGN KEY (branch_id)
        REFERENCES branch(branch_id) ON DELETE RESTRICT
);

CREATE TABLE service_job (
    job_id INT AUTO_INCREMENT PRIMARY KEY,
    vehicle_id INT NOT NULL,
    branch_id INT NOT NULL,
    booking_id INT UNIQUE,
    status ENUM('open', 'in_progress', 'completed', 'cancelled') NOT NULL DEFAULT 'open',
    opened_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at DATETIME NULL,
    CONSTRAINT fk_job_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicle(vehicle_id) ON DELETE RESTRICT,
    CONSTRAINT fk_job_branch FOREIGN KEY (branch_id)
        REFERENCES branch(branch_id) ON DELETE RESTRICT,
    CONSTRAINT fk_job_booking FOREIGN KEY (booking_id)
        REFERENCES booking(booking_id) ON DELETE RESTRICT
);

CREATE TABLE service_catalogue (
    service_id INT AUTO_INCREMENT PRIMARY KEY,
    service_code VARCHAR(20) NOT NULL UNIQUE,
    service_name VARCHAR(100) NOT NULL,
    standard_price DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_service_price CHECK (standard_price >= 0)
);

CREATE TABLE job_service (
    job_id INT NOT NULL,
    service_id INT NOT NULL,
    technician_id INT NULL,
    charged_price DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (job_id, service_id),
    CONSTRAINT fk_js_job FOREIGN KEY (job_id)
        REFERENCES service_job(job_id) ON DELETE CASCADE,
    CONSTRAINT fk_js_service FOREIGN KEY (service_id)
        REFERENCES service_catalogue(service_id) ON DELETE RESTRICT,
    CONSTRAINT fk_js_tech FOREIGN KEY (technician_id)
        REFERENCES technician(technician_id) ON DELETE RESTRICT,
    CONSTRAINT chk_js_price CHECK (charged_price >= 0)
);

CREATE TABLE part_catalogue (
    part_id INT AUTO_INCREMENT PRIMARY KEY,
    part_code VARCHAR(20) NOT NULL UNIQUE,
    part_name VARCHAR(100) NOT NULL,
    current_price DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_part_price CHECK (current_price >= 0)
);

CREATE TABLE job_part (
    job_id INT NOT NULL,
    part_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (job_id, part_id),
    CONSTRAINT fk_jp_job FOREIGN KEY (job_id)
        REFERENCES service_job(job_id) ON DELETE CASCADE,
    CONSTRAINT fk_jp_part FOREIGN KEY (part_id)
        REFERENCES part_catalogue(part_id) ON DELETE RESTRICT,
    CONSTRAINT chk_jp_qty CHECK (quantity > 0),
    CONSTRAINT chk_jp_price CHECK (unit_price >= 0)
);

CREATE TABLE invoice (
    invoice_id INT AUTO_INCREMENT PRIMARY KEY,
    job_id INT NOT NULL UNIQUE,
    issued_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    total_amount DECIMAL(10,2) NOT NULL,
    status ENUM('unpaid', 'partially_paid', 'paid') NOT NULL DEFAULT 'unpaid',
    CONSTRAINT fk_invoice_job FOREIGN KEY (job_id)
        REFERENCES service_job(job_id) ON DELETE RESTRICT,
    CONSTRAINT chk_invoice_total CHECK (total_amount >= 0)
);

CREATE TABLE payment (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    invoice_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    method ENUM('cash', 'card', 'bank_transfer') NOT NULL,
    CONSTRAINT fk_payment_invoice FOREIGN KEY (invoice_id)
        REFERENCES invoice(invoice_id) ON DELETE RESTRICT,
    CONSTRAINT chk_payment_amount CHECK (amount > 0)
);
```

## 5. Sample Data (INSERT Statements)

This sample script covers Ali's workflow (booked job, two technicians, two oil filters, split payments, and a subsequent catalogue price increase), plus a walk-in job with an unpaid invoice and a cancelled booking.

```sql
INSERT INTO branch (branch_name, address) VALUES
('Johar Town', 'Plot 14, Block G1, Johar Town, Lahore'),
('DHA Phase 5', 'Commercial Sector C, DHA Phase 5, Lahore');

INSERT INTO technician (branch_id, full_name, phone) VALUES
(1, 'Usman Tariq', '0300-1112233'),
(1, 'Bilal Ahmed', '0300-2223344'),
(2, 'Kamran Raza', '0300-3334455');

INSERT INTO customer (full_name, phone, email) VALUES
('Ali Khan', '0321-4445566', 'ali.khan@example.com'),
('Sara Malik', '0333-7778899', 'sara.malik@example.com');

INSERT INTO vehicle (customer_id, registration_no, make, model, manufacture_year) VALUES
(1, 'LEA-1234', 'Toyota', 'Corolla', 2021),
(2, 'LEB-5678', 'Honda', 'Civic', 2022);

INSERT INTO service_catalogue (service_code, service_name, standard_price) VALUES
('SRV-OIL', 'Oil Change', 2000.00),
('SRV-BRK', 'Brake Inspection', 1000.00),
('SRV-ALN', 'Wheel Alignment', 1500.00);

INSERT INTO part_catalogue (part_code, part_name, current_price) VALUES
('PRT-OF01', 'Oil Filter', 800.00),
('PRT-BP02', 'Front Brake Pads', 3500.00);

-- 1. Ali's booked visit (attended) & Sara's cancelled booking
INSERT INTO booking (customer_id, vehicle_id, branch_id, scheduled_at, status) VALUES
(1, 1, 1, '2026-12-01 10:00:00', 'attended'),
(2, 2, 2, '2026-12-03 14:00:00', 'cancelled');

-- 2. Ali's Job (Job 1) & Sara's Walk-in Job (Job 2, booking_id = NULL)
INSERT INTO service_job (vehicle_id, branch_id, booking_id, status, opened_at, completed_at) VALUES
(1, 1, 1, 'completed', '2026-12-01 10:05:00', '2026-12-01 11:30:00'),
(2, 2, NULL, 'completed', '2026-12-04 11:00:00', '2026-12-04 12:15:00');

-- 3. Services performed (storing charged_price at time of job)
INSERT INTO job_service (job_id, service_id, technician_id, charged_price) VALUES
(1, 1, 1, 2000.00),
(1, 2, 2, 1000.00),
(2, 3, 3, 1500.00);

-- 4. Parts used (2 oil filters @ 800 PKR on Job 1)
INSERT INTO job_part (job_id, part_id, quantity, unit_price) VALUES
(1, 1, 2, 800.00);

-- 5. Invoices (Job 1 = 2000 + 1000 + 1600 = 4600 PKR; Job 2 = 1500 PKR unpaid)
INSERT INTO invoice (job_id, issued_at, total_amount, status) VALUES
(1, '2026-12-01 11:35:00', 4600.00, 'paid'),
(2, '2026-12-04 12:20:00', 1500.00, 'unpaid');

-- 6. Ali's two instalments (3000 card + 1600 cash)
INSERT INTO payment (invoice_id, amount, payment_date, method) VALUES
(1, 3000.00, '2026-12-01 11:40:00', 'card'),
(1, 1600.00, '2026-12-05 16:00:00', 'cash');

-- 7. Later catalogue price update (Ali's invoice remains 4600 PKR)
UPDATE service_catalogue SET standard_price = 2500.00 WHERE service_code = 'SRV-OIL';
UPDATE part_catalogue SET current_price = 950.00 WHERE part_code = 'PRT-OF01';
```

## 6. Operational Queries

### (a) Vehicle Service History
Why: Joins `vehicle`, `service_job`, and `branch` so we can see all past and active visits for a registration number, using a `LEFT JOIN` on `invoice` so open jobs without an invoice still appear.

```sql
SELECT v.registration_no, v.make, v.model, j.job_id, b.branch_name,
       j.status, j.opened_at, j.completed_at, i.total_amount
FROM vehicle v
JOIN service_job j ON v.vehicle_id = j.vehicle_id
JOIN branch b      ON j.branch_id = b.branch_id
LEFT JOIN invoice i ON j.job_id = i.job_id
WHERE v.registration_no = 'LEA-1234'
ORDER BY j.opened_at DESC;
```

### (b) Services and Parts Used in a Job
Why: Uses two simple queries—one for services (with technician name) and one for parts (with quantity and subtotal)—so each table's columns stay clean.

```sql
-- Services on Job 1
SELECT sc.service_name, js.charged_price, t.full_name AS technician
FROM job_service js
JOIN service_catalogue sc ON js.service_id = sc.service_id
LEFT JOIN technician t    ON js.technician_id = t.technician_id
WHERE js.job_id = 1;

-- Parts on Job 1
SELECT pc.part_name, jp.quantity, jp.unit_price,
       (jp.quantity * jp.unit_price) AS subtotal
FROM job_part jp
JOIN part_catalogue pc ON jp.part_id = pc.part_id
WHERE jp.job_id = 1;
```

### (c) Invoice Totals, Paid Amounts, and Outstanding Balances
Why: Uses `LEFT JOIN` and `COALESCE(SUM(p.amount), 0)` so unpaid invoices with zero payments still appear with `0.00` paid and the full balance due.

```sql
SELECT i.invoice_id, i.job_id, i.status, i.total_amount,
       COALESCE(SUM(p.amount), 0.00) AS paid_amount,
       (i.total_amount - COALESCE(SUM(p.amount), 0.00)) AS outstanding_balance
FROM invoice i
LEFT JOIN payment p ON i.invoice_id = p.invoice_id
GROUP BY i.invoice_id, i.job_id, i.status, i.total_amount;
```

### (d) Completed Jobs per Branch for a Month
Why: Uses `LEFT JOIN` from `branch` to `service_job` with the date and status filter inside the `ON` clause so branches with zero completed jobs still show up with a count of `0`.

```sql
SELECT b.branch_name, COUNT(j.job_id) AS completed_jobs
FROM branch b
LEFT JOIN service_job j
    ON b.branch_id = j.branch_id
    AND j.status = 'completed'
    AND j.completed_at >= '2026-12-01 00:00:00'
    AND j.completed_at <  '2027-01-01 00:00:00'
GROUP BY b.branch_id, b.branch_name;
```

### (e) Jobs Assigned to a Technician
Why: Joins `job_service`, `service_job`, `vehicle`, and `service_catalogue` so a technician can see all jobs and tasks assigned to them.

```sql
SELECT t.full_name AS technician, j.job_id, v.registration_no,
       sc.service_name, j.status, j.opened_at
FROM job_service js
JOIN technician t         ON js.technician_id = t.technician_id
JOIN service_job j        ON js.job_id = j.job_id
JOIN vehicle v            ON j.vehicle_id = v.vehicle_id
JOIN service_catalogue sc ON js.service_id = sc.service_id
WHERE t.technician_id = 1
ORDER BY j.opened_at DESC;
```

## 7. Indexes & Delete Strategy

### Indexes Added
MySQL automatically indexes `PRIMARY KEY` and `UNIQUE` columns (such as `registration_no`, `service_code`, `part_code`, and `booking_id`). In addition, these composite indexes speed up common manager reports:

```sql
CREATE INDEX idx_job_branch_status_completed ON service_job (branch_id, status, completed_at);
CREATE INDEX idx_job_vehicle_opened ON service_job (vehicle_id, opened_at);
CREATE INDEX idx_job_service_tech ON job_service (technician_id, job_id);
```

### Delete Strategy (Preserving History)
* **Protect Financial & Service History:** `ON DELETE RESTRICT` is set on `customer`, `vehicle`, `service_job` (from `invoice`), `invoice` (from `payment`), and catalogue items. MySQL will block deleting any job that already has an invoice or any vehicle with past service records.
* **Cancel Instead of Delete:** If an open, unbilled job is cancelled before work starts, its status is updated to `'cancelled'` instead of deleting the row so an audit trail remains.