-- IT 505 · Class 10 · Example 1 — Monday's price review: six questions answered with a query inside a query.
-- Task: for the catalogue manager of Mercadillo 505, list the products priced above the average price, the customers
-- who ordered on Saturday, the producers without a sale on Saturday, the customers who never referred anybody,
-- the average basket, and the products that are expensive inside their own category.
-- Relation to the lecture: Each step is one sub-topic of Lesson 1. Real output from PostgreSQL 16.15; DuckDB 2.0.1
-- runs the same script and returns the same rows.
-- Abbreviations: SQL (Structured Query Language).
-- Database: the Mercadillo 505 reference database (fictional data), PostgreSQL 16 or later; DuckDB runs it unchanged.
-- Run: in DBeaver open this file on the database and press Alt+X (Execute script), or: psql -d mercadillo -f l1_price_review.sql
-- Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

-- Step 1 — the inner question first: what is the average price of the 35 products?
-- AVG adds the 35 prices and divides by 35; ROUND keeps two digits after the decimal point.
SELECT ROUND(AVG(unit_price), 2) AS average_price
-- The whole products table: there is no WHERE, so every product counts.
FROM products;
-- The outer question: which products cost more than that average?
-- The list shows the name and the price of each product that passes the test.
SELECT name, unit_price
-- One table is enough: products.
FROM products
-- The query between round brackets is the subquery. It runs first and returns one value, the average;
-- WHERE then compares the price of each product with that value.
WHERE unit_price > (SELECT AVG(unit_price) FROM products)
-- Most expensive first.
ORDER BY unit_price DESC;

-- Step 2 — a list from another table: which customers placed an order on Saturday 21 November 2026?
-- The result shows who they are and where they live.
SELECT customer_id, name, city
-- Only the customers table appears in the result.
FROM customers
-- IN keeps a customer when its number appears in the list that the subquery returns (the customer numbers of Saturday's orders).
WHERE customer_id IN (SELECT customer_id FROM orders WHERE order_date = DATE '2026-11-21')
-- Sorted by customer number.
ORDER BY customer_id;

-- Step 3 — is there at least one row? The producers with NO sale on Saturday 21 November 2026.
-- The result shows the name of each producer that passes the test.
SELECT pr.name AS producer_without_saturday_sale
-- The outer query reads the 15 producers one by one, under the alias pr.
FROM producers AS pr
-- NOT EXISTS is true when the subquery in the brackets returns no row at all for this producer.
WHERE NOT EXISTS (
    -- EXISTS only asks whether a row comes back, so the SELECT list does not matter; writing 1 is the usual choice.
    SELECT 1
    -- The subquery starts from the products ...
    FROM products AS p
    -- ... takes the order lines of each product ...
    INNER JOIN order_lines AS ol ON ol.product_id = p.product_id
    -- ... and the order of each line, because the date is stored in orders.
    INNER JOIN orders AS o ON o.order_id = ol.order_id
    -- p.producer_id = pr.producer_id uses the producer of the OUTER row: the subquery is correlated with it.
    WHERE p.producer_id = pr.producer_id
    -- Saturday only.
      AND o.order_date = DATE '2026-11-21'
-- The closing bracket ends the subquery.
)
-- Alphabetical order.
ORDER BY pr.name;

-- Step 4 — a mistake to recognise: the customers who have never referred anybody, written with NOT IN.
-- COUNT(*) is enough to see the problem.
SELECT COUNT(*) AS never_referred_wrong
-- All 154 customers.
FROM customers
-- The subquery returns every referred_by value, and 62 of them are NULL (customers who came without a referral).
-- A single NULL in the list makes NOT IN "unknown" for every customer, so no row is kept and the count is 0.
WHERE customer_id NOT IN (SELECT referred_by FROM customers);
-- The same question with NOT EXISTS, which a NULL does not disturb.
-- COUNT(*) again, so that the two answers can be compared.
SELECT COUNT(*) AS never_referred
-- The outer query reads each customer under the alias c.
FROM customers AS c
-- Keep c when no customer x names c as its referrer.
WHERE NOT EXISTS (SELECT 1 FROM customers AS x WHERE x.referred_by = c.customer_id);

-- Step 5 — a subquery in FROM: the average basket (the value of one order) over the whole period.
-- The outer query summarises the rows of the derived table t: how many orders, their average, the smallest and the largest.
SELECT COUNT(*) AS orders_with_lines, ROUND(AVG(t.order_total), 2) AS average_basket, MIN(t.order_total) AS smallest, MAX(t.order_total) AS largest
-- FROM reads the result of the subquery in brackets in the same way as it reads a table: this is a derived table.
FROM (
    -- One row per order: the order number and the sum of quantity times price of its lines.
    SELECT ol.order_id, SUM(ol.quantity * ol.unit_price) AS order_total
    -- The lines of all orders.
    FROM order_lines AS ol
    -- One group, and so one row, per order.
    GROUP BY ol.order_id
-- AS t gives the derived table its name; the SQL standard, SQL Server and MySQL require it.
) AS t;

-- Step 6 — a subquery that looks at the outer row: the products priced above the average of THEIR OWN category.
-- For each product: its category, its name, its price ...
SELECT ca.name AS category, p.name AS product, p.unit_price,
-- ... and the average price of its category. This subquery is computed again for each product p of the outer query.
       (SELECT ROUND(AVG(p2.unit_price), 2) FROM products AS p2 WHERE p2.category_id = p.category_id) AS category_average
-- The outer query reads the products ...
FROM products AS p
-- ... with the name of the category of each product.
INNER JOIN categories AS ca ON ca.category_id = p.category_id
-- The same correlated subquery as a filter: keep the product when its price is above the average of its category.
WHERE p.unit_price > (SELECT AVG(p2.unit_price) FROM products AS p2 WHERE p2.category_id = p.category_id)
-- Category by category, most expensive first.
ORDER BY ca.name, p.unit_price DESC;

-- Step 7 — subquery or join? The customers who placed at least one order in November 2026, counted in three ways.
-- Way 1, the subquery: the outer query reads customers only, so each customer is counted once.
SELECT COUNT(*) AS customers_with_in
-- The customers table alone.
FROM customers
-- Keep the customers whose number appears among the November orders.
WHERE customer_id IN (SELECT customer_id FROM orders WHERE order_date >= DATE '2026-11-01');
-- Way 2, the join without care: the result has one row per ORDER, so a customer with three November orders counts three times.
SELECT COUNT(*) AS rows_with_join
-- Customers on one side ...
FROM customers AS c
-- ... and their orders on the other: the join multiplies the customer rows (Class 9, row multiplication).
INNER JOIN orders AS o ON o.customer_id = c.customer_id
-- November only.
WHERE o.order_date >= DATE '2026-11-01';
-- Way 3, the join repaired: COUNT(DISTINCT ...) counts each customer number once.
SELECT COUNT(DISTINCT c.customer_id) AS customers_with_join
-- The same two tables.
FROM customers AS c
-- The same join condition: foreign key = primary key.
INNER JOIN orders AS o ON o.customer_id = c.customer_id
-- The same filter.
WHERE o.order_date >= DATE '2026-11-01';

-- ====================================================================================================
-- Step-by-step explanation (what each step did and why it matters)
-- ====================================================================================================
-- 1. Step 1 runs the inner question alone — the average price is 5.52 — and then uses it as a scalar subquery in
--    WHERE: 12 products cost more.
-- 2. Step 2 uses IN with a subquery that returns a list: the 7 customers who ordered on Saturday 21 November.
-- 3. Step 3 uses NOT EXISTS with a subquery that refers to the outer row: 10 producers had no sale on Saturday.
-- 4. Step 4 shows the NOT IN mistake: the list contains NULL, so the count is 0; NOT EXISTS gives the correct 90.
-- 5. Step 5 puts a subquery in FROM (a derived table named t): 717 orders with lines, average basket 28.96, from
--    1.20 to 131.70.
-- 6. Step 6 is a correlated subquery: each product is compared with the average of its own category; 15 products
--    pass.
-- 7. Step 7 counts November customers three ways: IN gives 105, a join gives 197 rows (one per order),
--    COUNT(DISTINCT …) returns to 105.
