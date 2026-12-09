-- IT 505 · Class 9 · Example 2 — Saturday's packing list: from two tables to five, then a two-column join and a self-join.
-- Task: give the packing team one row per product to pack (order, customer, product, producer, quantity),
-- the Madrid van its own list, customer care a complaint report per order line, and marketing the referral list.
-- Relation to the lecture: Each statement is one sub-topic of Lesson 2. Real output from PostgreSQL 16.15; the
-- same script returns the same rows in DuckDB 2.0.1.
-- Database: the Mercadillo 505 reference database (fictional data), PostgreSQL 16 or later; DuckDB runs it unchanged.
-- Run: in DBeaver open this file on the database and press Alt+X (Execute script), or: psql -d mercadillo -f l2_packing_list.sql
-- Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

-- Step 1 — two tables: which customer placed each Saturday order?
-- SELECT lists the wanted columns; each one is qualified with the alias of its table (o or c).
SELECT o.order_id, c.name, c.city
-- FROM names the first table, orders, and gives it the alias o.
FROM orders AS o
-- INNER JOIN adds customers as c; ON pairs each order with the customer whose primary key equals the order's foreign key.
INNER JOIN customers AS c ON o.customer_id = c.customer_id
-- WHERE keeps the orders of Saturday 21 November 2026.
WHERE o.order_date = DATE '2026-11-21'
-- ORDER BY sorts the rows by order number.
ORDER BY o.order_id;

-- Step 2 — three tables: one row per order LINE, so an order with two products gives two rows.
-- The product is still only a number here, because product_id is what order_lines stores.
SELECT o.order_id, c.name, ol.product_id, ol.quantity
-- The same first table.
FROM orders AS o
-- The same first join.
INNER JOIN customers AS c ON o.customer_id = c.customer_id
-- The new join: order_lines points to orders through order_id (one order, many lines).
INNER JOIN order_lines AS ol ON ol.order_id = o.order_id
-- The same day.
WHERE o.order_date = DATE '2026-11-21'
-- Sorted by order, then by product number.
ORDER BY o.order_id, ol.product_id;

-- Step 3 — five tables: the packing list, with readable product and producer names.
-- AS gives the output columns clear names, because three tables have a column called name.
SELECT o.order_id, c.name AS customer, p.name AS product, pr.name AS producer, ol.quantity
-- Start again from orders.
FROM orders AS o
-- Order to customer: foreign key orders.customer_id to primary key customers.customer_id.
INNER JOIN customers   AS c  ON o.customer_id  = c.customer_id
-- Order to its lines: order_lines.order_id to orders.order_id.
INNER JOIN order_lines AS ol ON ol.order_id    = o.order_id
-- Line to product: order_lines.product_id to products.product_id.
INNER JOIN products    AS p  ON p.product_id   = ol.product_id
-- Product to producer: products.producer_id to producers.producer_id.
INNER JOIN producers   AS pr ON pr.producer_id = p.producer_id
-- Saturday only.
WHERE o.order_date = DATE '2026-11-21'
-- Sorted by order, then alphabetically by product.
ORDER BY o.order_id, p.name;

-- Step 4 — filter the joined rows: the Madrid van takes only the lines of Madrid customers.
-- The same columns as the packing list, without the producer.
SELECT o.order_id, c.name AS customer, p.name AS product, ol.quantity
-- The same chain of joins, written on fewer lines.
FROM orders AS o
-- Customer of the order.
INNER JOIN customers   AS c  ON o.customer_id = c.customer_id
-- Lines of the order.
INNER JOIN order_lines AS ol ON ol.order_id   = o.order_id
-- Product of the line.
INNER JOIN products    AS p  ON p.product_id  = ol.product_id
-- WHERE may test a column of any joined table: here the date of the order AND the city of the customer.
WHERE o.order_date = DATE '2026-11-21' AND c.city = 'Madrid'
-- Sorted by order and product.
ORDER BY o.order_id, p.name;

-- Step 5 — a join on two columns. Customer care logs complaints per order LINE, whose key is (order_id, product_id).
-- A temporary table lives only for this session; it disappears at disconnection and changes nothing in the course database.
CREATE TEMPORARY TABLE line_complaints (order_id text, product_id integer, note text);
-- Two invented complaints: product 29 is the Sourdough loaf, product 32 the Olive oil 1 L (see the products table).
INSERT INTO line_complaints VALUES ('M505-1047', 29, 'crust burnt'), ('M505-1041', 32, 'bottle arrived dented');
-- WRONG on purpose: join on order_id only. Each complaint meets EVERY line of its order.
SELECT lc.order_id, lc.note, p.name AS product_on_the_line
-- Start from the complaints.
FROM line_complaints AS lc
-- Half of the key: the order number alone.
INNER JOIN order_lines AS ol ON ol.order_id = lc.order_id
-- Product names, to see which lines were matched.
INNER JOIN products AS p ON p.product_id = ol.product_id
-- Sorted for reading.
ORDER BY lc.order_id, p.name;
-- RIGHT: join on both columns of the key, combined with AND.
SELECT lc.order_id, lc.note, p.name AS product, ol.quantity
-- Start from the complaints again.
FROM line_complaints AS lc
-- The whole key: same order AND same product.
INNER JOIN order_lines AS ol ON ol.order_id = lc.order_id AND ol.product_id = lc.product_id
-- Product names.
INNER JOIN products AS p ON p.product_id = ol.product_id
-- Sorted by order.
ORDER BY lc.order_id;

-- Step 6 — a table joined with itself (self-join): customers.referred_by points to another row of customers.
-- Two aliases of the same table: c is the customer, r is the person who referred that customer.
SELECT c.name AS customer, r.name AS referred_by
-- The first copy of customers.
FROM customers AS c
-- The second copy: the referrer's primary key equals the customer's referred_by.
INNER JOIN customers AS r ON c.referred_by = r.customer_id
-- Sorted by customer number.
ORDER BY c.customer_id
-- The first five rows are enough to see the idea.
LIMIT 5;
-- Marketing's question: who brought the most customers? Join first, then group (GROUP BY comes from Class 6).
SELECT r.name AS referrer, COUNT(*) AS customers_brought
-- The same two copies of customers.
FROM customers AS c
-- The same self-join condition.
INNER JOIN customers AS r ON c.referred_by = r.customer_id
-- One result row per referrer.
GROUP BY r.name
-- Largest number first; names break ties.
ORDER BY customers_brought DESC, r.name
-- The top five.
LIMIT 5;

-- ====================================================================================================
-- Step-by-step explanation (what each step did and why it matters)
-- ====================================================================================================
-- 1. Step 1 joins orders and customers: 7 rows, one per Saturday order, with name and town.
-- 2. Step 2 adds order_lines: 8 rows. Two orders have two lines; M505-1045 has none and disappears.
-- 3. Step 3 adds products and producers: still 8 rows, now readable — the packing list.
-- 4. Step 4 filters the joined rows with WHERE c.city = 'Madrid': 5 rows for the Madrid van.
-- 5. Step 5 creates a temporary table of two complaints. Joined on order_id only, each complaint meets both lines
--    of its order (4 rows); joined on order_id AND product_id, each meets its own line (2 rows).
-- 6. Step 6 joins customers with itself through the aliases c and r: the first five customers and their
--    referrers, then the top five referrers (Rubén Gil, 7).
