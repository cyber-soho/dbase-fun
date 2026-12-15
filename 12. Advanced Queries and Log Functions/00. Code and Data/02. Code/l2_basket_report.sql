-- IT 505 · Class 10 · Example 2 — The November basket report: a long question cut into named steps with WITH.
-- Task: for the regional manager of Mercadillo 505, produce one row per town with the orders, the revenue and the
-- average basket of November 2026 (delivered and shipped orders), check every step, compare the towns per registered
-- customer, and list everybody who came to the market through the most active referrer.
-- Relation to the lecture: Each step is one sub-topic of Lesson 2. Real output from PostgreSQL 16.15; DuckDB 2.0.1
-- runs the same script and returns the same rows.
-- Database: the Mercadillo 505 reference database (fictional data), PostgreSQL 16 or later; DuckDB runs it unchanged.
-- Run: in DBeaver open this file on the database and press Alt+X (Execute script), or: psql -d mercadillo -f l2_basket_report.sql
-- Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

-- Step 1 — the average basket of Example 1 again, now with a named step in place of the subquery in FROM.
-- WITH opens the list of named steps; order_totals is the name we choose; AS ( starts the query of the step.
WITH order_totals AS (
    -- One row per order: the order number and the value of the order.
    SELECT ol.order_id, SUM(ol.quantity * ol.unit_price) AS order_total
    -- The lines of all orders.
    FROM order_lines AS ol
    -- One group, and so one row, per order.
    GROUP BY ol.order_id
-- The bracket closes the step. From here to the end of the statement, order_totals can be used in FROM in the same way as a table.
)
-- The main query: how many orders, and their average value.
SELECT COUNT(*) AS orders_with_lines, ROUND(AVG(order_total), 2) AS average_basket
-- FROM uses the name of the step.
FROM order_totals;

-- Step 2 — three steps in a chain: the November basket report per town.
-- First step, nov_orders: the orders that count — placed in November 2026 and delivered or shipped.
WITH nov_orders AS (
    -- Keep the order number and the customer number; the later steps need both.
    SELECT o.order_id, o.customer_id
    -- The orders table.
    FROM orders AS o
    -- From 1 November on, and only the orders that count as revenue: delivered or shipped.
    WHERE o.order_date >= DATE '2026-11-01' AND o.status IN ('delivered', 'shipped')
-- A comma separates two steps; the word WITH is written only once.
),
-- Second step, order_totals: it reads the first step by its name and adds the value of each order.
order_totals AS (
    -- One row per order: its number, its customer and its value.
    SELECT n.order_id, n.customer_id, SUM(ol.quantity * ol.unit_price) AS order_total
    -- The November orders of the first step ...
    FROM nov_orders AS n
    -- ... joined to their lines.
    INNER JOIN order_lines AS ol ON ol.order_id = n.order_id
    -- One row per order.
    GROUP BY n.order_id, n.customer_id
-- End of the second step.
)
-- The main query: one row per town with three measures.
SELECT c.city, COUNT(*) AS orders, SUM(t.order_total) AS revenue, ROUND(AVG(t.order_total), 2) AS average_basket
-- It reads the second step ...
FROM order_totals AS t
-- ... and joins the customers, because the town is stored in customers.
INNER JOIN customers AS c ON c.customer_id = t.customer_id
-- One row per town.
GROUP BY c.city
-- Largest revenue first.
ORDER BY revenue DESC;

-- Step 3 — check one step at a time: how many rows does the first step return?
-- The same first step as in Step 2, copied without any change.
WITH nov_orders AS (
    -- Order number and customer number.
    SELECT o.order_id, o.customer_id
    -- The orders table.
    FROM orders AS o
    -- The same filter.
    WHERE o.order_date >= DATE '2026-11-01' AND o.status IN ('delivered', 'shipped')
-- End of the step.
)
-- Only the main query changes: it counts the rows of the step that is being checked.
SELECT COUNT(*) AS nov_orders_rows
-- Read the step by its name.
FROM nov_orders;
-- The second check: the rows of the second step and the sum of its order values.
-- The first step again, on one line this time.
WITH nov_orders AS (SELECT o.order_id, o.customer_id FROM orders AS o WHERE o.order_date >= DATE '2026-11-01' AND o.status IN ('delivered', 'shipped')),
-- The second step again, on one line.
order_totals AS (SELECT n.order_id, n.customer_id, SUM(ol.quantity * ol.unit_price) AS order_total FROM nov_orders AS n INNER JOIN order_lines AS ol ON ol.order_id = n.order_id GROUP BY n.order_id, n.customer_id)
-- Count its rows and add its values: the sum must be the November revenue of Class 9, 5381.50.
SELECT COUNT(*) AS order_totals_rows, SUM(order_total) AS revenue
-- Read the second step by its name.
FROM order_totals;

-- Step 4 — two summaries at two different grains, each in its own step, then joined: nothing is counted twice.
-- First step, town_customers: one row per town with the number of registered customers (grain: one town).
WITH town_customers AS (
    -- The town and the number of customer rows in it.
    SELECT city, COUNT(*) AS customers
    -- The customers table alone: no join, so no row is repeated.
    FROM customers
    -- One row per town.
    GROUP BY city
-- A comma, then the second step.
),
-- Second step, town_sales: one row per town with the November orders and revenue (also one row per town).
town_sales AS (
    -- COUNT(DISTINCT ...) counts each order once although the join to the lines repeats it.
    SELECT c.city, COUNT(DISTINCT o.order_id) AS orders, SUM(ol.quantity * ol.unit_price) AS revenue
    -- Customers ...
    FROM customers AS c
    -- ... their orders ...
    INNER JOIN orders AS o ON o.customer_id = c.customer_id
    -- ... and the lines of those orders.
    INNER JOIN order_lines AS ol ON ol.order_id = o.order_id
    -- November, delivered or shipped.
    WHERE o.order_date >= DATE '2026-11-01' AND o.status IN ('delivered', 'shipped')
    -- One row per town.
    GROUP BY c.city
-- End of the second step.
)
-- The main query puts the two summaries side by side and divides one by the other.
SELECT tc.city, tc.customers, ts.orders, ts.revenue, ROUND(ts.revenue / tc.customers, 2) AS revenue_per_customer
-- One row per town from the first step ...
FROM town_customers AS tc
-- ... joined to one row per town from the second step: a join of one row with one row cannot multiply anything.
INNER JOIN town_sales AS ts ON ts.city = tc.city
-- Largest revenue first.
ORDER BY ts.revenue DESC;

-- Step 5 — the report of Step 2 written with nested subqueries: the same eight rows, much harder to read.
-- The outer query is the same as the main query of Step 2.
SELECT c.city, COUNT(*) AS orders, SUM(t.order_total) AS revenue, ROUND(AVG(t.order_total), 2) AS average_basket
-- The second step has become a subquery in FROM ...
FROM (
    -- ... with the same SELECT list ...
    SELECT n.order_id, n.customer_id, SUM(ol.quantity * ol.unit_price) AS order_total
    -- ... and the first step has become a subquery inside that subquery.
    FROM (
        -- The November orders.
        SELECT o.order_id, o.customer_id
        -- The orders table.
        FROM orders AS o
        -- The same filter.
        WHERE o.order_date >= DATE '2026-11-01' AND o.status IN ('delivered', 'shipped')
    -- The inner derived table needs a name: n.
    ) AS n
    -- The lines of each November order.
    INNER JOIN order_lines AS ol ON ol.order_id = n.order_id
    -- One row per order.
    GROUP BY n.order_id, n.customer_id
-- The outer derived table needs a name too: t.
) AS t
-- The town of each customer.
INNER JOIN customers AS c ON c.customer_id = t.customer_id
-- One row per town.
GROUP BY c.city
-- Largest revenue first.
ORDER BY revenue DESC;

-- Step 6 — a step that refers to itself: everybody who came to the market through Rubén Gil, directly or indirectly.
-- WITH RECURSIVE allows the step called chain to read its own rows.
WITH RECURSIVE chain AS (
    -- The starting row (the non-recursive term): Rubén Gil himself, at level 0; path will collect the names.
    SELECT c.customer_id, c.name, 0 AS level, c.name AS path
    -- The customers table.
    FROM customers AS c
    -- Only the starting customer.
    WHERE c.name = 'Rubén Gil'
    -- UNION ALL adds the rows of the recursive term to the rows found so far.
    UNION ALL
    -- The recursive term: a customer referred by somebody who is already in chain is one level deeper.
    SELECT c.customer_id, c.name, ch.level + 1, ch.path || ' > ' || c.name
    -- All customers ...
    FROM customers AS c
    -- ... joined to the rows found in the previous round: the customer's referred_by equals a customer number in chain.
    INNER JOIN chain AS ch ON c.referred_by = ch.customer_id
-- The database repeats the recursive term until a round adds no new row.
)
-- The main query shows the level, the name and the path of every row found.
SELECT level, name, path
-- Read the recursive step by its name.
FROM chain
-- Sorting by path keeps each referred customer under the person who referred them.
ORDER BY path;

-- Step 7 — the whole referral network by level: how many customers are 0, 1, 2, 3 and 4 steps from a customer nobody referred?
-- The same idea, starting from every customer without a referrer.
WITH RECURSIVE chain AS (
    -- Level 0: the customers whose referred_by is NULL.
    SELECT customer_id, 0 AS level
    -- The customers table.
    FROM customers
    -- IS NULL is the test for a missing value; = NULL would never be true.
    WHERE referred_by IS NULL
    -- Add the next level to the rows found so far.
    UNION ALL
    -- A customer referred by a customer of the previous level.
    SELECT c.customer_id, ch.level + 1
    -- All customers ...
    FROM customers AS c
    -- ... whose referrer is already in chain.
    INNER JOIN chain AS ch ON c.referred_by = ch.customer_id
-- End of the recursive step.
)
-- One row per level with the number of customers on it.
SELECT level, COUNT(*) AS customers
-- Read the recursive step.
FROM chain
-- One group per level.
GROUP BY level
-- From level 0 downwards.
ORDER BY level;

-- ====================================================================================================
-- Step-by-step explanation (what each step did and why it matters)
-- ====================================================================================================
-- 1. Step 1 writes the average basket of Example 1 with one named step, order_totals: 717 orders, 28.96 euros —
--    the same answer as the derived table.
-- 2. Step 2 chains nov_orders, order_totals and the main query: 8 towns, Madrid first with 96 orders, 2,961.20
--    euros and an average basket of 30.85.
-- 3. Step 3 checks the steps one at a time: nov_orders has 182 rows; order_totals has 181 rows and adds up to
--    5,381.50.
-- 4. Step 4 computes customers per town and sales per town in two separate steps and joins them: Madrid has 84
--    customers and 35.25 euros per customer; nothing is counted twice.
-- 5. Step 5 writes the report of Step 2 as a subquery inside a subquery: the same 8 rows, harder to read.
-- 6. Step 6 is a recursive step: starting from Rubén Gil it finds 13 customers on levels 1, 2 and 3, each with
--    the path of names that leads to them.
-- 7. Step 7 applies the same recursion to the whole table: 62 customers at level 0, then 46, 29, 14 and 3.
