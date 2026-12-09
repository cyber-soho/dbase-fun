-- =====================================================================================
-- IT 505 · Fundamentals of Database Technologies · Lab 3 — Ask and Choose · Part B
-- The join ladder — 8 tasks on the reference database (Build 1, 45 minutes)
-- Data: Mercadillo 505 reference database (fictional online market in Madrid; no real people).
-- Educational material — Cyber.SoHo / Asen Grozdanov. © 2026 Cyber.SoHo. All rights reserved.
-- Governed by the Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0):
-- https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
-- Every tool is open: PostgreSQL, DuckDB, SQLite (3.39 or later) or any other suitable DBMS (database management system) may be used.
-- =====================================================================================
-- How to work, for every task:
--   1. Read the business question.  2. Write the PREDICTION line: tables, key pairs, expected rows.
--   3. Write the query under it.     4. Run it and compare the row count with "Expected rows".
--   5. If the count differs, find out why before you move on (missing condition? wrong key? filter in the wrong place?).
-- The expected row counts were obtained on the reference database (rebuild it with IT505_mercadillo505_reference_db.sql).
-- Hand in this file, completed, with Lab 3 (it is the evidence of Build 1).

-- -------------------------------------------------------------------------------------
-- Task 1 — Saturday's delivery sheet, one week earlier
-- Business question: The courier needs every order of Saturday 14 November 2026 with the customer's name and town.
-- Tables: orders, customers
-- PREDICTION (fill in): key pair(s) = ............................ ; expected rows = ....
-- Expected rows (reference database): 7
-- Hint: Two tables, one key pair. Start FROM orders, because the question is about orders.
-- -------------------------------------------------------------------------------------
-- Your query:


-- -------------------------------------------------------------------------------------
-- Task 2 — What is inside order M505-1020?
-- Business question: Customer care asks for the lines of order M505-1020: product name, quantity, unit price and line amount.
-- Tables: order_lines, products
-- PREDICTION (fill in): key pair(s) = ............................ ; expected rows = ....
-- Expected rows (reference database): 3
-- Hint: The amount of a line is quantity × unit price; the price stored on the line is the price paid.
-- -------------------------------------------------------------------------------------
-- Your query:


-- -------------------------------------------------------------------------------------
-- Task 3 — The packing list of 14 November
-- Business question: The packing team wants one row per product to pack on 14 November: order, customer, product, producer, quantity.
-- Tables: orders, customers, order_lines, products, producers
-- PREDICTION (fill in): key pair(s) = ............................ ; expected rows = ....
-- Expected rows (reference database): 21
-- Hint: Five tables, four joins: one JOIN … ON per arrow of the diagram. Predict: the result has one row per order line of that day.
-- -------------------------------------------------------------------------------------
-- Your query:


-- -------------------------------------------------------------------------------------
-- Task 4 — November orders from Leganés
-- Business question: The van for Leganés runs once a week. Logistics wants every November 2026 order placed by a customer who lives in Leganés.
-- Tables: orders, customers
-- PREDICTION (fill in): key pair(s) = ............................ ; expected rows = ....
-- Expected rows (reference database): 15
-- Hint: The town is in customers, the date in orders: join first, then filter on columns of both tables. Use a half-open date range.
-- -------------------------------------------------------------------------------------
-- Your query:


-- -------------------------------------------------------------------------------------
-- Task 5 — Referrals across towns
-- Business question: Marketing wants the referrals between customers of different towns: the referred customer, the town, the referrer and the referrer's town.
-- Tables: customers (twice)
-- PREDICTION (fill in): key pair(s) = ............................ ; expected rows = ....
-- Expected rows (reference database): 66
-- Hint: A self-join: the same table twice, two aliases (c = customer, r = referrer). All referrals are 92; keep those with different towns.
-- -------------------------------------------------------------------------------------
-- Your query:


-- -------------------------------------------------------------------------------------
-- Task 6 — Customers who have not referred anyone yet
-- Business question: Marketing will send a referral voucher to every customer who has not referred anybody yet.
-- Tables: customers (twice)
-- PREDICTION (fill in): key pair(s) = ............................ ; expected rows = ....
-- Expected rows (reference database): 90
-- Hint: Keep every customer (LEFT JOIN), look for someone they referred, keep the rows where nobody was found (IS NULL). 154 customers − 64 referrers.
-- -------------------------------------------------------------------------------------
-- Your query:


-- -------------------------------------------------------------------------------------
-- Task 7 — Customers with no order in October
-- Business question: Sales wants the customers who placed no order in October 2026, to call them before Christmas.
-- Tables: customers, orders
-- PREDICTION (fill in): key pair(s) = ............................ ; expected rows = ....
-- Expected rows (reference database): 18
-- Hint: The date belongs to the optional table (orders), so it goes in ON. Put it in WHERE and you get 0 rows: explain why in one sentence.
-- -------------------------------------------------------------------------------------
-- Your query:

-- Then the same question with the date condition moved to WHERE. Run it, note the row count, explain in one sentence.
-- Your second query:


-- -------------------------------------------------------------------------------------
-- Task 8 — November revenue per customer town
-- Business question: Finance wants, for November 2026 (orders delivered or shipped), per customer town: the number of orders, of customers, of lines, and the revenue. The towns must add up to the November total.
-- Tables: customers, orders, order_lines
-- PREDICTION (fill in): key pair(s) = ............................ ; expected rows = ....
-- Expected rows (reference database): 8
-- Hint: One row = one order line after the joins: count orders and customers with COUNT(DISTINCT …). The 8 towns must add up to 5,381.50.
-- -------------------------------------------------------------------------------------
-- Your query:

-- Then the reconciliation: the November total over all lines (delivered or shipped) must equal the sum of your 8 rows.
-- Your check query:


-- End of the join ladder. Row counts all equal to the expected ones? Then go to Build 2: lab3_partB_queries_TEMPLATE.sql
