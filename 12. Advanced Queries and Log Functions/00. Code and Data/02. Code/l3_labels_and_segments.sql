-- IT 505 · Class 10 · Example 3 — Labels and segments: decisions written inside a query with CASE, COALESCE and NULLIF.
-- Task: for the marketing team of Mercadillo 505, label every order as small, medium or large, show who referred each
-- customer (or "no referral"), protect a division against zero, count cancelled and returned orders per month in one
-- row, and sort the 154 customers into three segments.
-- Relation to the lecture: Each step is one sub-topic of Lesson 3. Real output from PostgreSQL 16.15, including
-- the real error message of Step 5. DuckDB 2.0.1 returns the same numbers in every step; in Step 5 it returns NULL
-- where PostgreSQL reports the division by zero.
-- Database: the Mercadillo 505 reference database (fictional data), PostgreSQL 16 or later; DuckDB runs every step
-- (in Step 5 it returns NULL where PostgreSQL stops with "division by zero").
-- Run: in DBeaver open this file on the database and press Alt+X (Execute script), or: psql -d mercadillo -f l3_labels_and_segments.sql
-- Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

-- Step 1 — a label per row: Saturday's seven orders as small, medium or large.
-- A named step (Lesson 2) first computes the value of each Saturday order.
WITH order_totals AS (
    -- One row per order: its number, its customer and the sum of its lines.
    SELECT o.order_id, o.customer_id, SUM(ol.quantity * ol.unit_price) AS order_total
    -- All orders ...
    FROM orders AS o
    -- ... with their lines if they have any: LEFT JOIN keeps the order that has no line (Class 9).
    LEFT JOIN order_lines AS ol ON ol.order_id = o.order_id
    -- Saturday 21 November 2026.
    WHERE o.order_date = DATE '2026-11-21'
    -- One row per order.
    GROUP BY o.order_id, o.customer_id
-- End of the step.
)
-- The main query shows the order, the customer, the value and the label.
SELECT t.order_id, c.name AS customer, t.order_total,
-- CASE starts the decision; the database tests the WHEN conditions from top to bottom.
       CASE
-- First condition: under 15 euros the label is small.
           WHEN t.order_total < 15 THEN 'small'
-- Tested only if the first was not true: under 40 euros the label is medium.
           WHEN t.order_total < 40 THEN 'medium'
-- Third condition: 40 euros or more is large.
           WHEN t.order_total >= 40 THEN 'large'
-- ELSE catches the rows for which no condition was true: here the order whose value is NULL.
           ELSE 'no lines'
-- END closes the CASE expression; AS names the new column.
       END AS order_size
-- Read the step ...
FROM order_totals AS t
-- ... and the customer of each order.
INNER JOIN customers AS c ON c.customer_id = t.customer_id
-- Sorted by order number.
ORDER BY t.order_id;

-- Step 2 — the same labels for all 718 orders, then one row per label.
-- The same step without the date filter: the value of every order.
WITH order_totals AS (
    -- Order number and order value.
    SELECT o.order_id, SUM(ol.quantity * ol.unit_price) AS order_total
    -- All orders ...
    FROM orders AS o
    -- ... with their lines if they have any.
    LEFT JOIN order_lines AS ol ON ol.order_id = o.order_id
    -- One row per order.
    GROUP BY o.order_id
-- A comma: a second step follows.
),
-- Second step, labelled: every order with its label.
labelled AS (
    -- The CASE expression of Step 1, written on one line.
    SELECT order_id, order_total, CASE WHEN order_total < 15 THEN 'small' WHEN order_total < 40 THEN 'medium' WHEN order_total >= 40 THEN 'large' ELSE 'no lines' END AS order_size
    -- Read the first step.
    FROM order_totals
-- End of the second step.
)
-- One row per label: how many orders, and how much money.
SELECT order_size, COUNT(*) AS orders, SUM(order_total) AS revenue
-- Read the second step.
FROM labelled
-- One group per label.
GROUP BY order_size
-- Most frequent label first.
ORDER BY orders DESC;

-- Step 3 — true, false and unknown: four counts on the column referred_by (98 is the customer number of Rubén Gil).
-- COUNT(*) counts all customers; each FILTER keeps only the rows for which its condition is TRUE.
SELECT COUNT(*) AS all_customers,
-- Referred by customer 98: the comparison is true for 7 customers.
       COUNT(*) FILTER (WHERE referred_by = 98) AS referred_by_98,
-- "Not referred by 98" written with <>: true for 85 customers only.
       COUNT(*) FILTER (WHERE referred_by <> 98) AS not_98_with_operator,
-- The 62 customers without a referral: for them both comparisons above are unknown, so neither count includes them.
       COUNT(*) FILTER (WHERE referred_by IS NULL) AS referred_by_is_null,
-- IS DISTINCT FROM treats NULL as a value that can be compared: 85 + 62 = 147.
       COUNT(*) FILTER (WHERE referred_by IS DISTINCT FROM 98) AS not_98_null_included
-- The customers table.
FROM customers;

-- Step 4 — COALESCE: show the referrer's name, or the text 'no referral' when there is none.
-- The customer, and the first value that is not NULL among the referrer's name and the replacement text.
SELECT c.customer_id, c.name AS customer, COALESCE(r.name, 'no referral') AS referred_by
-- The customers table in the role of the customer ...
FROM customers AS c
-- ... and a second time in the role of the referrer; LEFT JOIN keeps the customers who have no referrer (Class 9).
LEFT JOIN customers AS r ON r.customer_id = c.referred_by
-- The seven customers of Saturday's delivery sheet (Class 9).
WHERE c.customer_id IN (23, 50, 99, 100, 106, 108, 131)
-- Sorted by customer number.
ORDER BY c.customer_id;
-- COALESCE also decides what an order without lines is worth: nothing (NULL) or zero.
-- The named step nov: the November orders with their value; SUM over no line returns NULL.
WITH nov AS (
    -- Order number and value.
    SELECT o.order_id, SUM(ol.quantity * ol.unit_price) AS order_total
    -- All orders ...
    FROM orders AS o
    -- ... with their lines if they have any.
    LEFT JOIN order_lines AS ol ON ol.order_id = o.order_id
    -- November 2026, delivered or shipped.
    WHERE o.order_date >= DATE '2026-11-01' AND o.status IN ('delivered', 'shipped')
    -- One row per order.
    GROUP BY o.order_id
-- End of the step.
)
-- AVG ignores NULL: the first average divides by 181 orders; with COALESCE the empty order counts as 0 and it divides by 182.
SELECT COUNT(*) AS orders, COUNT(order_total) AS orders_with_a_value, ROUND(AVG(order_total), 2) AS average_ignoring_null, ROUND(AVG(COALESCE(order_total, 0)), 2) AS average_null_as_zero
-- Read the step.
FROM nov;

-- Step 5 — NULLIF: the average value of one order line per producer on Saturday 21 November 2026.
-- First step, saturday_lines: the lines sold that day with their value.
WITH saturday_lines AS (
    -- The product of the line and quantity times price.
    SELECT ol.product_id, ol.quantity * ol.unit_price AS line_value
    -- The order lines ...
    FROM order_lines AS ol
    -- ... with their order, for the date.
    INNER JOIN orders AS o ON o.order_id = ol.order_id
    -- Saturday only.
    WHERE o.order_date = DATE '2026-11-21'
-- A comma: a second step follows.
),
-- Second step, per_producer: every producer with the number of lines and the revenue of that day.
per_producer AS (
    -- COUNT(column) gives 0 for a producer without lines; COALESCE turns the empty sum (NULL) into 0.00.
    SELECT pr.name AS producer, COUNT(sl.product_id) AS lines, COALESCE(SUM(sl.line_value), 0.00) AS revenue
    -- All 15 producers ...
    FROM producers AS pr
    -- ... their products ...
    LEFT JOIN products AS p ON p.producer_id = pr.producer_id
    -- ... and Saturday's lines of those products, if any.
    LEFT JOIN saturday_lines AS sl ON sl.product_id = p.product_id
    -- One row per producer.
    GROUP BY pr.name
-- End of the second step.
)
-- The division: revenue divided by the number of lines. Ten producers have 0 lines, so the database must divide by zero.
SELECT producer, lines, revenue, ROUND(revenue / lines, 2) AS value_per_line
-- Read the second step.
FROM per_producer
-- Largest revenue first.
ORDER BY revenue DESC, producer;
-- The same report with the division protected by NULLIF.
-- The first step, on one line.
WITH saturday_lines AS (SELECT ol.product_id, ol.quantity * ol.unit_price AS line_value FROM order_lines AS ol INNER JOIN orders AS o ON o.order_id = ol.order_id WHERE o.order_date = DATE '2026-11-21'),
-- The second step, on one line.
per_producer AS (SELECT pr.name AS producer, COUNT(sl.product_id) AS lines, COALESCE(SUM(sl.line_value), 0.00) AS revenue FROM producers AS pr LEFT JOIN products AS p ON p.producer_id = pr.producer_id LEFT JOIN saturday_lines AS sl ON sl.product_id = p.product_id GROUP BY pr.name)
-- NULLIF(lines, 0) returns NULL when lines is 0, and a division by NULL gives NULL: an empty cell, not an error.
SELECT producer, lines, revenue, ROUND(revenue / NULLIF(lines, 0), 2) AS value_per_line
-- Read the second step.
FROM per_producer
-- Largest revenue first.
ORDER BY revenue DESC, producer;

-- Step 6 — counting with a condition: the orders of each month, with the cancelled and the returned ones side by side.
-- EXTRACT takes the month number out of the date (9, 10 or 11); COUNT(*) counts all orders of the month.
SELECT EXTRACT(MONTH FROM order_date) AS month, COUNT(*) AS orders,
-- FILTER (WHERE ...) lets this COUNT see only the cancelled orders (PostgreSQL, DuckDB, SQLite).
       COUNT(*) FILTER (WHERE status = 'cancelled') AS cancelled,
-- The form that works in every database, SQL Server and MySQL included: CASE gives 1 or 0 and SUM adds them up.
       SUM(CASE WHEN status = 'returned' THEN 1 ELSE 0 END) AS returned,
-- The share of orders that brought no money; NULLIF protects the division if a month ever has no order.
       ROUND(100.0 * COUNT(*) FILTER (WHERE status IN ('cancelled', 'returned')) / NULLIF(COUNT(*), 0), 1) AS percent_lost
-- The orders table.
FROM orders
-- One row per month.
GROUP BY EXTRACT(MONTH FROM order_date)
-- In time order.
ORDER BY month;

-- Step 7 — sorting customers into segments: occasional (1 to 3 orders), regular (4 to 6) and loyal (7 or more).
-- First step, per_customer: every customer with the number of orders placed.
WITH per_customer AS (
    -- COUNT(o.order_id) counts the orders of the customer; it would give 0 for a customer without orders.
    SELECT c.customer_id, c.name, COUNT(o.order_id) AS orders
    -- All customers ...
    FROM customers AS c
    -- ... with their orders if they have any.
    LEFT JOIN orders AS o ON o.customer_id = c.customer_id
    -- One row per customer.
    GROUP BY c.customer_id, c.name
-- A comma: a second step follows.
),
-- Second step, segmented: the CASE expression turns the number of orders into a segment name.
segmented AS (
    -- The conditions are tested from top to bottom, so 'regular' is reached only when orders is below 7.
    SELECT customer_id, name, orders, CASE WHEN orders >= 7 THEN 'loyal' WHEN orders >= 4 THEN 'regular' ELSE 'occasional' END AS segment
    -- Read the first step.
    FROM per_customer
-- End of the second step.
)
-- One row per segment: how many customers, how many orders, and the average number of orders per customer.
SELECT segment, COUNT(*) AS customers, SUM(orders) AS orders, ROUND(AVG(orders), 1) AS orders_per_customer
-- Read the second step.
FROM segmented
-- One group per segment.
GROUP BY segment
-- Largest segment first.
ORDER BY customers DESC;

-- ====================================================================================================
-- Step-by-step explanation (what each step did and why it matters)
-- ====================================================================================================
-- 1. Step 1 labels Saturday's seven orders with CASE: four small, two medium, and 'no lines' for the order whose
--    value is NULL.
-- 2. Step 2 labels all 718 orders and groups by label: 340 medium, 208 small, 169 large, 1 without lines.
-- 3. Step 3 counts customers by referred_by: 7 equal to 98, 85 different from 98 with <>, 62 NULL; IS DISTINCT
--    FROM gives 147.
-- 4. Step 4 uses COALESCE twice: the referrer's name or 'no referral', and the average basket with the empty
--    order ignored (29.73) or counted as zero (29.57).
-- 5. Step 5 divides revenue by lines per producer: PostgreSQL stops with 'division by zero'; with NULLIF(lines,
--    0) the ten producers without lines get an empty cell.
-- 6. Step 6 counts with a condition inside the aggregate: per month the orders, the cancelled ones (FILTER) and
--    the returned ones (SUM(CASE …)), and the percentage of both.
-- 7. Step 7 combines a named step and CASE: orders per customer become the segments occasional (60), regular (58)
--    and loyal (36).
