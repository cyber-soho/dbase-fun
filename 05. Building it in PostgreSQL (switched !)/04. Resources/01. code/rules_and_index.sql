-- IT 505 · Class 4 · Example 3 — rules_and_index.sql: constraints, delete rules, an index, ALTER and DROP. Educational material — Cyber.SoHo / Asen Grozdanov. Fictional data (Mercadillo 505).
-- Run it after schema.sql, on the same database. The six tests are SUPPOSED to fail: read each error message.

-- Change the existing table customers; ALTER TABLE adds the rule without touching the rows already stored.
ALTER TABLE customers
-- UNIQUE refuses a second row with the same e-mail; the name customers_email_key appears in every error message.
  ADD CONSTRAINT customers_email_key UNIQUE (email);

-- Add the column status to the table orders.
ALTER TABLE orders
-- Text, required, and 'new' when an INSERT does not give a value.
  ADD COLUMN status text NOT NULL DEFAULT 'new'
-- CHECK states a condition that every row must satisfy: only these four values are allowed.
  CHECK (status IN ('new', 'shipped', 'delivered', 'cancelled'));

-- When an order is stored without a date, the database writes the date of the day.
ALTER TABLE orders ALTER COLUMN order_date SET DEFAULT CURRENT_DATE;

-- The value rule of Class 3, “the quantity must be greater than zero”, becomes a constraint with its own name.
ALTER TABLE order_lines
-- A quantity of 0 or less is refused from now on.
  ADD CONSTRAINT order_lines_quantity_check CHECK (quantity > 0);

-- Add to products the number of units in the warehouse.
ALTER TABLE products
-- A whole number, required, 0 by default, never negative: Lesson 4 relies on this rule.
  ADD COLUMN stock integer NOT NULL DEFAULT 0 CHECK (stock >= 0);

-- Replace the foreign key from order_lines to orders; Lesson 2 created it without a delete rule.
ALTER TABLE order_lines
-- Remove the old constraint by its name.
  DROP CONSTRAINT order_lines_order_id_fkey,
-- Add it again with ON DELETE CASCADE: when an order is deleted, its lines are deleted with it.
  ADD CONSTRAINT order_lines_order_id_fkey FOREIGN KEY (order_id) REFERENCES orders (order_id) ON DELETE CASCADE;

-- Three products, with their price and the units in stock.
INSERT INTO products (name, unit_price, stock) VALUES
-- Product 1.
  ('Manchego cheese 250 g', 7.40, 12),
-- Product 2.
  ('Olive oil 1 L',         9.80, 30),
-- Product 3.
  ('Turrón 300 g',          6.90,  8);
-- Three orders: one for each customer; status takes its default value 'new'.
INSERT INTO orders (order_id, order_date, customer_id) VALUES
-- An order of customer 1, Lucía.
  ('M505-1041', '2026-11-21', 1),
-- An order of customer 2, Javier.
  ('M505-1042', '2026-11-21', 2),
-- An order of customer 3, Marta.
  ('M505-1043', '2026-11-21', 3);
-- Three order lines: order, product, quantity.
INSERT INTO order_lines (order_id, product_id, quantity) VALUES
-- Order M505-1041 contains 2 units of product 1.
  ('M505-1041', 1, 2),
-- The same order also contains 1 unit of product 2.
  ('M505-1041', 2, 1),
-- Order M505-1043 contains 3 units of product 3.
  ('M505-1043', 3, 3);

-- The name is required, so a row that gives no name is refused.
INSERT INTO customers (name, email) VALUES (NULL, 'ana.lopez@example.es');

-- This e-mail address belongs to customer 1 already.
INSERT INTO customers (name, email, city) VALUES ('Lucía F.', 'lucia.fernandez@example.es', 'Madrid');

-- Zero units in an order line make no sense, and the CHECK constraint says so.
INSERT INTO order_lines (order_id, product_id, quantity) VALUES ('M505-1042', 1, 0);

-- 'lost' is not one of the four allowed values, so the UPDATE is refused.
UPDATE orders SET status = 'lost' WHERE order_id = 'M505-1041';

-- There is no customer number 99, so the foreign key refuses this order.
INSERT INTO orders (order_id, customer_id) VALUES ('M505-1099', 99);

-- Only the order number and the customer are given ...
INSERT INTO orders (order_id, customer_id) VALUES ('M505-1044', 2)
-- ... and RETURNING shows what the database filled in by default.
RETURNING order_id, order_date, status;

-- Customer 1 has order M505-1041; without a delete rule the foreign key refuses to leave that order without a customer.
DELETE FROM customers WHERE customer_id = 1;

-- Delete order M505-1043; its order line is deleted with it, because of ON DELETE CASCADE.
DELETE FROM orders WHERE order_id = 'M505-1043';

-- Count the lines that still belong to the deleted order.
SELECT count(*) AS lines_of_1043 FROM order_lines WHERE order_id = 'M505-1043';

-- Use one process for each query, so that the plans below are short and easy to read.
SET max_parallel_workers_per_gather = 0;
-- Create a table from the result of a query.
CREATE TABLE order_archive AS
-- Each number g from 1 to 200,000 becomes one archived order; 5,000 customers, so each customer has 40 orders.
SELECT g AS archive_id, (g % 5000) + 1 AS customer_id, DATE '2025-01-01' + (g % 365) AS order_date
-- generate_series produces the numbers 1, 2, 3 … 200000, one per row.
FROM generate_series(1, 200000) AS g;
-- ANALYZE counts the rows and values, so that the planner can choose well.
ANALYZE order_archive;

-- EXPLAIN ANALYZE runs the query and shows how the rows were found; the options remove times and costs, which change from one computer to another.
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
-- The question: every archived order of customer 42.
SELECT * FROM order_archive WHERE customer_id = 42;

-- Build a B-tree index: a sorted list of the customer numbers, each with the place of its row in the table.
CREATE INDEX order_archive_customer_idx ON order_archive (customer_id);

-- The same EXPLAIN, word for word.
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
-- The same question; only the index is new.
SELECT * FROM order_archive WHERE customer_id = 42;

-- information_schema.columns describes every column: its type, whether it may be empty, and its default value.
SELECT column_name, data_type, is_nullable, column_default
-- The description of the columns ...
FROM information_schema.columns
-- ... of the table orders ...
WHERE table_name = 'orders'
-- ... in the order of their definition.
ORDER BY ordinal_position;

-- The archive was only needed for the index test: DROP TABLE removes the table, its rows and its index.
DROP TABLE order_archive;
