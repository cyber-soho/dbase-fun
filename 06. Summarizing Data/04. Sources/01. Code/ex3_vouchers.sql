-- IT 505 · Class 6 · Example 3 — The thank-you vouchers.
-- Runs in PostgreSQL 16 or later (tested on 16.15). Steps 6 and 7 fail on purpose: they show two classic error messages.
-- Every statement below is preceded by comments; each comment line explains the code line directly under it.

-- Step 1 (FROM). The first step of the processing order reads the table: how many rows are there?
-- COUNT(*) counts the rows that FROM delivers.
SELECT COUNT(*) AS rows_after_from
-- The table of order lines.
FROM sales;

-- Step 2 (WHERE). WHERE judges one row at a time and keeps the lines of orders that count for the voucher.
-- COUNT(*) now counts the rows that survive WHERE.
SELECT COUNT(*) AS rows_after_where
-- The table of order lines.
FROM sales
-- IN lists the accepted values; cancelled and returned orders are removed here, before any grouping.
WHERE status IN ('delivered', 'shipped');

-- Step 3 (GROUP BY). The remaining rows are split into one group per customer; psql prints the number of rows at the end.
-- The grouping column and the number of different orders of each customer.
SELECT customer_name, COUNT(DISTINCT order_id) AS orders
-- The table of order lines.
FROM sales
-- Only the kept lines enter the groups.
WHERE status IN ('delivered', 'shipped')
-- One group — and so one result row — per customer.
GROUP BY customer_name;

-- Step 4 (HAVING). HAVING judges each finished group by an aggregate and keeps the loyal customers.
-- Same columns as in step 3.
SELECT customer_name, COUNT(DISTINCT order_id) AS orders
-- The table of order lines.
FROM sales
-- Row filter first.
WHERE status IN ('delivered', 'shipped')
-- Then the groups.
GROUP BY customer_name
-- Then the group filter; the aggregate is written again because the alias does not exist yet at this step.
HAVING COUNT(DISTINCT order_id) >= 10;

-- Step 5. The final query, laid out one clause per line, with the business question as its first comment.
-- Customers with at least 10 delivered or shipped orders: the voucher list.
-- Customers with at least 10 delivered or shipped orders (voucher list)
-- SELECT is processed after HAVING: it computes the two columns of the three remaining groups.
SELECT   customer_name,
-- The alias orders is created here, at the SELECT step.
         COUNT(DISTINCT order_id) AS orders
-- FROM: the table.
FROM     sales
-- WHERE: the row condition of the rule.
WHERE    status IN ('delivered', 'shipped')
-- GROUP BY: one group per customer.
GROUP BY customer_name
-- HAVING: the group condition of the rule.
HAVING   COUNT(DISTINCT order_id) >= 10
-- ORDER BY runs after SELECT, so it may use the alias; customer_name breaks ties in a stable way.
ORDER BY orders DESC, customer_name;

-- Step 6. This statement fails on purpose: WHERE runs before GROUP BY, so it cannot count orders per customer.
-- The SELECT list is correct.
SELECT customer_name, COUNT(DISTINCT order_id) AS orders
-- The table of order lines.
FROM sales
-- The mistake: a condition on an aggregate written in WHERE.
WHERE COUNT(DISTINCT order_id) >= 10
-- The grouping that WHERE would need does not exist yet.
GROUP BY customer_name;

-- Step 7. This statement also fails on purpose in PostgreSQL: HAVING uses the alias orders, which is created later, in SELECT.
-- The alias is defined here …
SELECT customer_name, COUNT(DISTINCT order_id) AS orders
-- The table of order lines.
FROM sales
-- Row filter.
WHERE status IN ('delivered', 'shipped')
-- Groups.
GROUP BY customer_name
-- … and used here, too early. MySQL and DuckDB accept it; PostgreSQL does not.
HAVING orders >= 10;

-- Step 8. A top-N question on the same filtered rows: which five products bring the most revenue?
-- One group per product and its revenue.
SELECT product, SUM(unit_price * quantity) AS revenue
-- The table of order lines.
FROM sales
-- Only delivered and shipped orders count as revenue.
WHERE status IN ('delivered', 'shipped')
-- One group per product.
GROUP BY product
-- Largest revenue first; product breaks any tie.
ORDER BY revenue DESC, product
-- LIMIT keeps the first five rows of the sorted result.
LIMIT 5;
