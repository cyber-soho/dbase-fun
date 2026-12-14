-- ====================================================================================================
-- IT 505 · Class 11 · Example 1 — One trusted Monday revenue figure, and a customer list without e-mail addresses
-- Task: store the monthly-revenue question once as a view; give an intern a view without e-mail addresses;
--       compare an ordinary view with a materialized view; see which views can be updated.
-- Lecture link: Lesson 1 — Views: questions with a name.
-- Run it on: your local copy of the Mercadillo 505 reference database (PostgreSQL 16 or later), e.g. in DBeaver.
-- Run the four examples in order: 1, 2, 3, then the notebook of example 4.
-- All data are fictional. Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
-- © 2026 Cyber.SoHo / Asen Grozdanov — educational use in IT 505 only.
-- ====================================================================================================

-- ---- Step 1 — Create a schema for today's objects
-- A schema is a named folder inside the database; everything we create today goes into the schema class11, so one command can remove it later.
CREATE SCHEMA IF NOT EXISTS class11;

-- ---- Step 2 — Search class11 first, then public
-- The search path tells PostgreSQL where to look for names we write without a schema: first class11 (our new objects), then public (the reference tables).
SET search_path TO class11, public;

-- ---- Step 3 — Store the monthly-revenue question as a view
-- CREATE OR REPLACE VIEW stores the query below under the name v_monthly_revenue; OR REPLACE lets us run the script again without an error.
CREATE OR REPLACE VIEW v_monthly_revenue AS
-- date_trunc cuts every order date back to the first day of its month, so all the orders of November fall into one group called 2026-11-01.
SELECT date_trunc('month', o.order_date)::date AS month,
-- COUNT(DISTINCT ...) counts each order once, even though an order appears on several order lines after the join.
       COUNT(DISTINCT o.order_id) AS orders,
-- Revenue is quantity times unit price, added up over every order line of the month.
       SUM(ol.quantity * ol.unit_price) AS revenue
-- The first base table: one row per order (date, customer, payment method, status).
FROM public.orders AS o
-- The second base table: one row per product inside an order; the join condition links each line to its order.
JOIN public.order_lines AS ol ON ol.order_id = o.order_id
-- The business rule that caused two different November figures: only delivered or shipped orders count as revenue.
WHERE o.status IN ('delivered', 'shipped')
-- One result row per month; GROUP BY 1 means 'group by the first column of the SELECT list'.
GROUP BY 1;

-- ---- Step 4 — Read the view as if it were a table
-- Reading the view runs its stored query on the current rows of the base tables and returns one row per month.
SELECT * FROM v_monthly_revenue ORDER BY month;

-- ---- Step 5 — A view that hides the e-mail addresses
-- This second view shows only three columns of customers; the e-mail column is simply not in the SELECT list.
CREATE OR REPLACE VIEW v_customer_directory AS
-- customer_id, name and city are enough to count customers per city, which is all the intern needs.
SELECT customer_id, name, city
-- The base table that holds the e-mail addresses; the view reads it, the intern will not.
FROM public.customers;

-- ---- Step 6 — Use the privacy view for a real question
-- The intern's question — how many customers per city — is answered entirely from the view.
SELECT city, COUNT(*) AS customers
-- FROM names the view exactly as it would name a table.
FROM v_customer_directory
-- One row per city, largest group first.
GROUP BY city ORDER BY customers DESC;

-- ---- Step 7 — Create the intern's role only if it does not exist yet
-- DO runs a small anonymous block of PL/pgSQL code (Lesson 2 explains this language); we need it because CREATE ROLE has no IF NOT EXISTS.
DO $$
-- BEGIN opens the block of statements.
BEGIN
-- pg_roles lists every role of the server; we look for one called marketing_intern.
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'marketing_intern') THEN
-- NOLOGIN: this role is a group of permissions; a real person would log in with their own role that belongs to it.
    CREATE ROLE marketing_intern NOLOGIN;
-- END IF closes the condition.
  END IF;
-- END closes the block, and $$ closes the text of the code.
END $$;

-- ---- Step 8 — Give the role the view, not the table
-- USAGE on the schema lets the role see the names inside class11 (it still needs a permission on each object).
GRANT USAGE ON SCHEMA class11 TO marketing_intern;
-- SELECT on the view only: the role may read the three columns of v_customer_directory and nothing else.
GRANT SELECT ON v_customer_directory TO marketing_intern;

-- ---- Step 9 — Act as the intern and read the view
-- SET ROLE makes our session use the permissions of marketing_intern, so we can test what the intern can and cannot do.
SET ROLE marketing_intern;
-- Reading the view works: the view runs with the rights of its owner, and the intern has SELECT on the view.
SELECT * FROM v_customer_directory ORDER BY customer_id LIMIT 3;

-- ---- Step 10 — Act as the intern and try the table
-- Reading the e-mail column directly from the table is refused, because nobody granted the intern SELECT on customers.
SELECT email FROM public.customers LIMIT 1;

-- ---- Step 11 — Go back to our own role
-- RESET ROLE returns the session to the role we logged in with (postgres in the reference set-up).
RESET ROLE;

-- ---- Step 12 — Store the answer: a materialized view
-- A materialized view stores the rows of the result at the moment it is created (or refreshed), not only the query.
CREATE MATERIALIZED VIEW IF NOT EXISTS mv_category_revenue AS
-- Revenue per product category, with the same business rule on the status.
SELECT c.name AS category, SUM(ol.quantity * ol.unit_price) AS revenue
-- Four tables are needed: order lines (amounts), products (category of each product), categories (names) and orders (status).
FROM public.order_lines AS ol
-- Each order line points to one product.
JOIN public.products   AS p ON p.product_id  = ol.product_id
-- Each product points to one category.
JOIN public.categories AS c ON c.category_id = p.category_id
-- Each order line belongs to one order, which carries the status.
JOIN public.orders     AS o ON o.order_id    = ol.order_id
-- Only delivered or shipped orders count, exactly as in v_monthly_revenue.
WHERE o.status IN ('delivered', 'shipped')
-- One stored row per category.
GROUP BY c.name;

-- ---- Step 13 — Make sure the stored rows are current
-- REFRESH runs the stored query again and replaces the stored rows (useful if the script is run a second time).
REFRESH MATERIALIZED VIEW mv_category_revenue;
-- Reading a materialized view only reads its stored rows; nothing is recomputed.
SELECT * FROM mv_category_revenue ORDER BY revenue DESC;

-- ---- Step 14 — Start a test that we will undo
-- BEGIN opens a transaction (Class 5): nothing below becomes permanent until COMMIT, and ROLLBACK will undo all of it.
BEGIN;

-- ---- Step 15 — A new (test) order arrives
-- A test order on 30 November for customer 111, delivered; the order number M505-TEST makes it easy to recognise.
INSERT INTO public.orders (order_id, order_date, customer_id, payment_method, status) VALUES ('M505-TEST', DATE '2026-11-30', 111, 'card', 'delivered');
-- Two esparto baskets at their catalogue price, 18.50 each, so the test adds 37.00 to November and to the Crafts category.
INSERT INTO public.order_lines (order_id, product_id, quantity, unit_price) SELECT 'M505-TEST', product_id, 2, unit_price FROM public.products WHERE name = 'Esparto basket';

-- ---- Step 16 — The ordinary view sees the new order at once
-- The view recomputes from the base tables, so November rises from 5,381.50 to 5,418.50 immediately.
SELECT month, revenue FROM v_monthly_revenue WHERE month = DATE '2026-11-01';

-- ---- Step 17 — The materialized view does not
-- The materialized view still shows its stored figure for Crafts: the new order is invisible to it.
SELECT category, revenue FROM mv_category_revenue WHERE category = 'Crafts';

-- ---- Step 18 — Refresh, then read again
-- REFRESH recomputes the stored rows from the current data (including our uncommitted test order).
REFRESH MATERIALIZED VIEW mv_category_revenue;
-- Now Crafts includes the two baskets: 4,867.50 + 37.00 = 4,904.50.
SELECT category, revenue FROM mv_category_revenue WHERE category = 'Crafts';

-- ---- Step 19 — A simple view can be updated
-- v_customer_directory reads one table without grouping, so each of its rows is exactly one row of customers: PostgreSQL can pass the change through.
UPDATE v_customer_directory SET city = 'Madrid' WHERE customer_id = 3;
-- The change reached the base table: customer 3 (Lola Cano) now has the city Madrid — inside our test transaction only.
SELECT customer_id, name, city FROM public.customers WHERE customer_id = 3;

-- ---- Step 20 — Undo the whole test
-- ROLLBACK cancels everything since BEGIN: the test order, its line, the refresh and the city change disappear.
ROLLBACK;

-- ---- Step 21 — Check that everything is back to normal
-- November is again 5,381.50: the reference database is exactly as before the test.
SELECT month, revenue FROM v_monthly_revenue WHERE month = DATE '2026-11-01';
-- Crafts is again 4,867.50, because the refresh was part of the transaction that we rolled back.
SELECT category, revenue FROM mv_category_revenue WHERE category = 'Crafts';

-- ---- Step 22 — A grouped view cannot be updated
-- One row of v_monthly_revenue is the sum of hundreds of order lines; PostgreSQL cannot know which lines to change, so it refuses and says why.
UPDATE v_monthly_revenue SET revenue = 0 WHERE month = DATE '2026-11-01';

-- ---- Step 23 — List what we created today
-- information_schema.tables lists tables and views; table_type tells them apart (materialized views are listed separately below).
SELECT table_name, table_type FROM information_schema.tables WHERE table_schema = 'class11' ORDER BY table_name;
-- pg_matviews lists the materialized views of the database.
SELECT matviewname FROM pg_matviews WHERE schemaname = 'class11';
