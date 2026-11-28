-- IT 505 · Class 6 · Example 2 — The category board for the producers' meeting.
-- Runs in PostgreSQL 16 or later (tested on 16.15). Step 5 fails on purpose: it shows the error message of the GROUP BY rule.
-- Every statement below is preceded by comments; each comment line explains the code line directly under it.

-- Step 1. The nine Saturday lines again, now sorted by category: the future groups are already visible.
-- We show the category first because it is the column we are going to group by.
SELECT category, product, unit_price, quantity
-- The table of order lines.
FROM sales
-- One day only, so that the groups are small enough to check by eye.
WHERE order_date = DATE '2026-11-21'
-- Sorting by category puts the lines of each future group next to each other.
ORDER BY category, order_id, product;

-- Step 2. GROUP BY category: one group per category value, and the aggregates run once per group.
-- category is the grouping column, so it may appear as it is; the three other columns are aggregates.
SELECT category, COUNT(*) AS lines, SUM(quantity) AS units, SUM(unit_price * quantity) AS sales_value
-- The table of order lines.
FROM sales
-- WHERE runs before GROUP BY: only the Saturday lines enter the groups.
WHERE order_date = DATE '2026-11-21'
-- GROUP BY makes the four groups that this day contains.
GROUP BY category
-- ORDER BY sorts the four result rows by name.
ORDER BY category;

-- Step 3. The same grouping on all 1,937 lines: six categories, six rows.
-- One grouping column and one aggregate with an alias.
SELECT category, SUM(unit_price * quantity) AS sales_value
-- No WHERE: every line enters a group.
FROM sales
-- One group per category.
GROUP BY category
-- Largest value first; ORDER BY may use the alias because it is processed after SELECT.
ORDER BY sales_value DESC;

-- Step 4. Grouping by a calculation: EXTRACT(MONTH FROM order_date) returns 9, 10 or 11.
-- The month expression is written in SELECT so that each result row shows its month.
SELECT EXTRACT(MONTH FROM order_date) AS month,
-- Orders per month: an order has one date, so each order falls in exactly one month.
       COUNT(DISTINCT order_id) AS orders,
-- Sales value per month.
       SUM(unit_price * quantity) AS sales_value
-- The table of order lines.
FROM sales
-- The same expression again in GROUP BY: it defines the groups.
GROUP BY EXTRACT(MONTH FROM order_date)
-- Months in calendar order.
ORDER BY month;

-- Step 5. This statement breaks the rule on purpose: product is neither grouped nor aggregated.
-- A category has several products; the database cannot choose one of them for the category's row.
SELECT category, product, SUM(quantity) AS units
-- The table of order lines.
FROM sales
-- Only category is a grouping column, so PostgreSQL refuses the query.
GROUP BY category;

-- Step 6. First correction: put product inside an aggregate — here, how many different products each category has.
-- COUNT(DISTINCT product) is an aggregate, so the rule is respected.
SELECT category, COUNT(DISTINCT product) AS products, SUM(quantity) AS units
-- The table of order lines.
FROM sales
-- Still one group per category: six rows.
GROUP BY category
-- Alphabetical order of the categories.
ORDER BY category;

-- Step 7. Second correction: group by both columns. Here category and status: one group per combination.
-- Both shown columns are grouping columns; the count is the aggregate.
SELECT category, status, COUNT(*) AS lines
-- The table of order lines.
FROM sales
-- Six categories × four statuses: every combination occurs, so 24 groups.
GROUP BY category, status
-- Sorted by category, then status, to read the result as a grid.
ORDER BY category, status;
