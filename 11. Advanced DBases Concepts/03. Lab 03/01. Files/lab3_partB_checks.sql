-- =====================================================================================
-- IT 505 · Fundamentals of Database Technologies · Lab 3 — Ask and Choose · Part B
-- Helper checks for any join (use them on the reference database or on your own)
-- Data: Mercadillo 505 reference database (fictional online market in Madrid; no real people).
-- Educational material — Cyber.SoHo / Asen Grozdanov. © 2026 Cyber.SoHo. All rights reserved.
-- Governed by the Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0):
-- https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
-- Every tool is open: PostgreSQL, DuckDB, SQLite (3.39 or later) or any other suitable DBMS (database management system) may be used.
-- =====================================================================================

-- 1. How many rows does each table have? (needed to predict a join's row count)
SELECT 'customers' AS table_name, COUNT(*) AS rows FROM customers
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_lines', COUNT(*) FROM order_lines
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'producers', COUNT(*) FROM producers
UNION ALL SELECT 'categories', COUNT(*) FROM categories;

-- 2. Is the key I join on unique on the 'one' side? (0 rows = unique, the join will not multiply rows)
SELECT customer_id, COUNT(*) FROM customers GROUP BY customer_id HAVING COUNT(*) > 1;

-- 3. Are there foreign-key values without a partner? (rows that an INNER JOIN would drop)
SELECT COUNT(*) AS orders_without_lines
FROM orders AS o LEFT JOIN order_lines AS ol ON ol.order_id = o.order_id
WHERE ol.order_id IS NULL;

-- 4. Grain check: after the join, does one row still mean what I think? (more rows than orders = one row per line)
SELECT COUNT(*) AS rows_after_join, COUNT(DISTINCT o.order_id) AS distinct_orders
FROM orders AS o INNER JOIN order_lines AS ol ON ol.order_id = o.order_id
WHERE o.order_date = DATE '2026-11-14';

-- 5. Reconciliation pattern: the groups must add up to the total computed without GROUP BY.
--    Replace the inner query with your Question 3 query.
SELECT SUM(revenue) AS sum_of_groups
FROM (
  SELECT c.city, SUM(ol.quantity * ol.unit_price) AS revenue
  FROM customers AS c
  INNER JOIN orders AS o ON o.customer_id = c.customer_id
  INNER JOIN order_lines AS ol ON ol.order_id = o.order_id
  WHERE o.order_date >= DATE '2026-11-01' AND o.order_date < DATE '2026-12-01'
    AND o.status IN ('delivered', 'shipped')
  GROUP BY c.city
) AS g;
