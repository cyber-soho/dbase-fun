-- ====================================================================================================
-- IT 505 · Class 11 · Example 2 — How much has this customer bought? Close the day. Keep a price history.
-- Task: a function that answers customer service in one call; a procedure that writes one summary row per day;
--       a first look at a trigger that records every price change by itself (tested, then undone).
-- Lecture link: Lesson 2 — Functions and stored procedures.
-- Run it after Example 1, on your local copy of the Mercadillo 505 reference database (PostgreSQL 16 or later).
-- All data are fictional. Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
-- © 2026 Cyber.SoHo / Asen Grozdanov — educational use in IT 505 only.
-- ====================================================================================================

-- ---- Step 1 — Work in today's schema
-- Same search path as in Example 1: new objects go into class11, the reference tables are found in public.
SET search_path TO class11, public;

-- ---- Step 2 — Create the function customer_total
-- Header: the function's name and its one parameter, p_customer_id, a whole number (the p_ prefix marks a parameter).
CREATE OR REPLACE FUNCTION customer_total(p_customer_id INTEGER)
-- RETURNS says what comes out: one exact decimal number, the amount in euros.
RETURNS NUMERIC
-- The body is written in PL/pgSQL, PostgreSQL's procedural language: SQL plus variables, IF and loops.
LANGUAGE plpgsql
-- AS $$ opens the body; everything until the closing $$ is the code of the function, stored as text.
AS $$
-- DECLARE starts the list of variables used inside the function.
DECLARE
-- v_total holds the amount while we compute it (the v_ prefix marks a variable).
  v_total NUMERIC;
-- BEGIN starts the statements of the body.
BEGIN
-- COALESCE turns 'no rows, so the sum is NULL' into 0; INTO stores the result in the variable instead of displaying it.
  SELECT COALESCE(SUM(ol.quantity * ol.unit_price), 0) INTO v_total
-- The same two tables as the monthly view: orders and their order lines.
    FROM public.orders AS o JOIN public.order_lines AS ol ON ol.order_id = o.order_id
-- Only this customer's orders: here the parameter is used like a value in the WHERE clause.
   WHERE o.customer_id = p_customer_id
-- The same business rule as in Lesson 1: delivered or shipped orders only.
     AND o.status IN ('delivered', 'shipped');
-- IF chooses a path: when the total is zero we also write a message for the person who called the function.
  IF v_total = 0 THEN
-- RAISE NOTICE prints a message (DBeaver shows it in the Output tab); % is replaced by the value after the comma.
    RAISE NOTICE 'Customer % has no delivered or shipped orders', p_customer_id;
-- END IF closes the condition.
  END IF;
-- RETURN sends the value back to the query that called the function.
  RETURN v_total;
-- END closes the body.
END;
-- $$ closes the text of the body, and the semicolon ends the CREATE FUNCTION statement.
$$;

-- ---- Step 3 — Call it for the best customer
-- A function is called inside a query; customer 111 (Víctor Cano) is the largest customer of the reference database.
SELECT customer_total(111) AS victor_cano;

-- ---- Step 4 — Call it a second time
-- Lab 3 Part D asks for two test calls: here is the second one, for customer 9 (Noa Ramos).
SELECT customer_total(9) AS noa_ramos;

-- ---- Step 5 — Call it for a customer who does not exist
-- There is no customer 999: the sum is NULL, COALESCE makes it 0, and the IF branch prints the notice.
SELECT customer_total(999) AS nobody;

-- ---- Step 6 — Use the function on every row
-- Because it returns a value, the function can be used on every row of a query, like a column that is computed on demand.
SELECT customer_id, name, customer_total(customer_id) AS total
-- customers is the base table; the function runs once per customer.
FROM public.customers
-- The five customers who bought the most.
ORDER BY total DESC LIMIT 5;

-- ---- Step 7 — A table for the daily summary
-- The procedure below writes into this table: one row per sales day (the primary key forbids two rows for the same day).
CREATE TABLE IF NOT EXISTS daily_sales (
-- The day being summarised.
  sales_day   DATE PRIMARY KEY,
-- How many delivered or shipped orders were placed that day.
  orders      INTEGER NOT NULL,
-- Their revenue, in euros with two decimals.
  revenue     NUMERIC(10,2) NOT NULL,
-- When the row was written; DEFAULT now() fills it in automatically.
  recorded_at TIMESTAMPTZ NOT NULL DEFAULT now()
-- Closing bracket and end of statement.
);

-- ---- Step 8 — Create the procedure record_daily_sales
-- A procedure has a name and parameters like a function, but it is made to do a job, not to return a value.
CREATE OR REPLACE PROCEDURE record_daily_sales(p_day DATE)
-- Same language as the function.
LANGUAGE plpgsql
-- Opening of the body.
AS $$
-- Two variables for the two numbers of the summary.
DECLARE
-- Number of orders of the day.
  v_orders  INTEGER;
-- Revenue of the day.
  v_revenue NUMERIC(10,2);
-- Start of the statements.
BEGIN
-- One query fills both variables: a count of orders and a sum of amounts (0 when there were no orders).
  SELECT COUNT(DISTINCT o.order_id), COALESCE(SUM(ol.quantity * ol.unit_price), 0) INTO v_orders, v_revenue
-- Orders and their lines, as before.
    FROM public.orders AS o JOIN public.order_lines AS ol ON ol.order_id = o.order_id
-- Only the requested day, and only delivered or shipped orders.
   WHERE o.order_date = p_day AND o.status IN ('delivered', 'shipped');
-- A day without orders is still recorded, but we say so.
  IF v_orders = 0 THEN
-- The notice tells the person who ran the job that the row will contain zeros.
    RAISE NOTICE 'No delivered or shipped orders on %', p_day;
-- End of the condition.
  END IF;
-- The job itself: write the summary row.
  INSERT INTO daily_sales (sales_day, orders, revenue) VALUES (p_day, v_orders, v_revenue)
-- If the day was already recorded (the job ran twice), overwrite that row instead of failing on the primary key.
  ON CONFLICT (sales_day) DO UPDATE SET orders = EXCLUDED.orders, revenue = EXCLUDED.revenue, recorded_at = now();
-- End of the body.
END;
-- End of the text and of the statement.
$$;

-- ---- Step 9 — Run the job for 19 November
-- A procedure is run with CALL, as a statement of its own; 19 November was the busiest day of the reference data.
CALL record_daily_sales(DATE '2026-11-19');

-- ---- Step 10 — Run the job for 20 November
-- No orders were placed on 20 November: the procedure records zeros and prints the notice.
CALL record_daily_sales(DATE '2026-11-20');

-- ---- Step 11 — Look at what the job wrote
-- The procedure returned nothing, but it changed data: two rows are now in daily_sales.
SELECT sales_day, orders, revenue FROM daily_sales ORDER BY sales_day;

-- ---- Step 12 — Trigger test: start a transaction
-- The trigger is only a first look: we build it inside a transaction and undo it at the end, so the reference tables stay unchanged.
BEGIN;

-- ---- Step 13 — A table for the price history
-- One row per price change: which product, the old price, the new price, and when.
CREATE TABLE price_history (product_id INTEGER, old_price NUMERIC(8,2), new_price NUMERIC(8,2), changed_at TIMESTAMPTZ DEFAULT now());

-- ---- Step 14 — The trigger function
-- A trigger function has no parameters and RETURNS trigger; the database calls it, not a person.
CREATE FUNCTION log_price_change() RETURNS trigger LANGUAGE plpgsql AS $$
-- Start of the body.
BEGIN
-- OLD is the row before the change and NEW the row after it; we only log a real change of price.
  IF NEW.unit_price <> OLD.unit_price THEN
-- Write one row into the history table.
    INSERT INTO price_history (product_id, old_price, new_price) VALUES (OLD.product_id, OLD.unit_price, NEW.unit_price);
-- End of the condition.
  END IF;
-- An AFTER trigger must still return a row; NEW is the usual choice.
  RETURN NEW;
-- End of the body and of the statement.
END; $$;

-- ---- Step 15 — Attach the trigger to products
-- The trigger: after every UPDATE of the column unit_price, for each changed row, run log_price_change().
CREATE TRIGGER trg_price_history AFTER UPDATE OF unit_price ON public.products
-- FOR EACH ROW: once per changed product; EXECUTE FUNCTION names the function to run.
FOR EACH ROW EXECUTE FUNCTION log_price_change();

-- ---- Step 16 — Change a price — and nothing else
-- An ordinary UPDATE: the producer raised the price of olive oil from 9.80 to 10.20. Nobody writes to price_history.
UPDATE public.products SET unit_price = 10.20 WHERE name = 'Olive oil 1 L';

-- ---- Step 17 — The history row appeared by itself
-- The trigger fired: one row with the old and the new price.
SELECT product_id, old_price, new_price FROM price_history;

-- ---- Step 18 — Undo the trigger test
-- ROLLBACK removes the price change, the history table, the trigger and its function: the reference database is unchanged.
ROLLBACK;

-- ---- Step 19 — List the routines that stay
-- information_schema.routines lists functions and procedures; routine_type tells them apart.
SELECT routine_name, routine_type FROM information_schema.routines WHERE routine_schema = 'class11' ORDER BY routine_name;
