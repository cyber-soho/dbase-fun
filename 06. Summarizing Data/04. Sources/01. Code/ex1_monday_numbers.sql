-- IT 505 · Class 6 · Example 1 — Monday's five numbers.
-- Runs in PostgreSQL 16 or later (tested on 16.15) and unchanged in DuckDB 2.0. Table: sales (create it with class06_setup.sql).
-- Every statement below is preceded by comments; each comment line explains the code line directly under it.

-- Step 1. List the order lines of one day, so that every later number can be checked by eye.
-- SELECT names the four columns we want to see: the order, the product, the price of one unit and the quantity.
SELECT order_id, product, unit_price, quantity
-- FROM names the table; one row of sales is one order line (the grain of the table).
FROM sales
-- WHERE keeps the rows of one day; DATE '2026-11-21' is a date written in the standard SQL form.
WHERE order_date = DATE '2026-11-21'
-- ORDER BY sorts by order and product, so that the listing is the same at every run.
ORDER BY order_id, product;

-- Step 2. COUNT(*) counts rows, whatever they contain: the result is the number of order lines.
-- The alias lines (AS lines) names the result column so that the reader knows what was counted.
SELECT COUNT(*) AS lines
-- The same table as before.
FROM sales
-- The same day as before: the answer must be 9.
WHERE order_date = DATE '2026-11-21';

-- Step 3. COUNT(column) counts only the rows where that column is not NULL.
-- Order M505-1045 has no quantity, so this count is one less than COUNT(*).
SELECT COUNT(quantity) AS lines_with_quantity
-- Same table.
FROM sales
-- Same day.
WHERE order_date = DATE '2026-11-21';

-- Step 4. COUNT(DISTINCT column) counts the different values; on order_id that is the number of orders.
-- Two orders (M505-1041 and M505-1047) have two lines each, so 9 lines are 7 orders.
SELECT COUNT(DISTINCT order_id) AS orders
-- Same table.
FROM sales
-- Same day.
WHERE order_date = DATE '2026-11-21';

-- Step 5. SUM adds the values of a numeric column and skips NULL.
-- The result is the number of units sold that day, as far as we know.
SELECT SUM(quantity) AS units
-- Same table.
FROM sales
-- Same day.
WHERE order_date = DATE '2026-11-21';

-- Step 6. A calculation inside SUM: the value of each line is computed first, then the values are added.
-- For the line with no quantity, unit_price * quantity is NULL, and SUM skips it.
SELECT SUM(unit_price * quantity) AS sales_value
-- Same table.
FROM sales
-- Same day.
WHERE order_date = DATE '2026-11-21';

-- Step 7. AVG divides the sum of the known values by their number: 12 ÷ 8, not 12 ÷ 9.
-- ROUND(…, 2) keeps two decimals; without it PostgreSQL shows many more.
SELECT ROUND(AVG(quantity), 2) AS avg_quantity
-- Same table.
FROM sales
-- Same day.
WHERE order_date = DATE '2026-11-21';

-- Step 8. MIN and MAX return the smallest and the largest value — a value, not the row it comes from.
-- Two aggregate functions can share one SELECT list; the result is still one row.
SELECT MIN(unit_price) AS cheapest, MAX(unit_price) AS dearest
-- Same table.
FROM sales
-- Same day.
WHERE order_date = DATE '2026-11-21';

-- Step 9. The query of the Monday meeting: five aggregates in one SELECT list, one WHERE, no GROUP BY.
-- Orders: each order number is counted once, whatever its number of lines.
SELECT COUNT(DISTINCT order_id) AS orders,
-- Customers: the e-mail address identifies a customer, so we count different addresses.
       COUNT(DISTINCT customer_email) AS customers,
-- Units: the sum of the known quantities.
       SUM(quantity) AS units,
-- Sales value: the sum of the values of the lines.
       SUM(unit_price * quantity) AS sales_value,
-- Average basket: value divided by orders — not AVG of the lines — rounded to cents.
       ROUND(SUM(unit_price * quantity) / COUNT(DISTINCT order_id), 2) AS avg_basket
-- The table of order lines.
FROM sales
-- BETWEEN keeps the seven days from Monday 16 to Sunday 22 November, both included.
WHERE order_date BETWEEN DATE '2026-11-16' AND DATE '2026-11-22';

-- Step 10. The same SELECT list without WHERE: the whole table is one group.
-- Orders in the whole table.
SELECT COUNT(DISTINCT order_id) AS orders,
-- Customers in the whole table.
       COUNT(DISTINCT customer_email) AS customers,
-- Units in the whole table (the 10 unknown quantities are skipped).
       SUM(quantity) AS units,
-- Value of all lines, all statuses (Lesson 4 will restrict it to real revenue).
       SUM(unit_price * quantity) AS sales_value,
-- Average basket over the whole period.
       ROUND(SUM(unit_price * quantity) / COUNT(DISTINCT order_id), 2) AS avg_basket
-- No WHERE: every row of sales is read.
FROM sales;
