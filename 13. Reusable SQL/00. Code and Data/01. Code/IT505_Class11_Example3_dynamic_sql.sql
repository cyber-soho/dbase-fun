-- ====================================================================================================
-- IT 505 · Class 11 · Example 3 — The data-quality page and the product search box
-- Task: count the rows of whichever table is named, with dynamic SQL built safely (format and %I);
--       show how glued-together text lets typed input change a query, and how a parameter ($1 with USING) prevents it.
-- Lecture link: Lesson 3 — Dynamic SQL, safely.
-- Run it after Examples 1 and 2, on your local copy of the Mercadillo 505 reference database (PostgreSQL 16 or later).
-- The unsafe function exists only to be measured and is dropped at the end. Never keep such code in a database.
-- All data are fictional. Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
-- © 2026 Cyber.SoHo / Asen Grozdanov — educational use in IT 505 only.
-- ====================================================================================================

-- ---- Step 1 — Work in today's schema
-- New objects go into class11; the reference tables are found in public.
SET search_path TO class11, public;

-- ---- Step 2 — A function that counts the rows of any named table
-- The parameter is the NAME of a table, as text; a table name cannot be an ordinary query parameter, so the SQL text must be built.
CREATE OR REPLACE FUNCTION count_rows(p_table TEXT)
-- A row count can be large, so BIGINT (a 64-bit whole number) is returned.
RETURNS BIGINT
-- PL/pgSQL, as in Lesson 2.
LANGUAGE plpgsql
-- Opening of the body.
AS $$
-- Variables of the function.
DECLARE
-- v_sql will hold the text of the statement we build.
  v_sql   TEXT;
-- v_count will hold the answer.
  v_count BIGINT;
-- Start of the statements.
BEGIN
-- Allow-list: accept the name only if it is a real table of the schema public (information_schema lists them).
  IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = p_table) THEN
-- RAISE EXCEPTION stops the function with our own error message; nothing is executed.
    RAISE EXCEPTION 'There is no table called "%" in schema public', p_table;
-- End of the check.
  END IF;
-- format() builds the text; %I inserts the name as an identifier, adding double quotes whenever the name needs them.
  v_sql := format('SELECT COUNT(*) FROM public.%I', p_table);
-- Show the exact statement that will run, so we can read it.
  RAISE NOTICE 'Running: %', v_sql;
-- EXECUTE runs the text as an SQL statement; INTO keeps the single result in v_count.
  EXECUTE v_sql INTO v_count;
-- Send the count back.
  RETURN v_count;
-- End of the body.
END;
-- End of the text and of the statement.
$$;

-- ---- Step 3 — Count one table
-- The function builds and runs SELECT COUNT(*) FROM public.orders.
SELECT count_rows('orders') AS orders;

-- ---- Step 4 — Count every table: the data-quality page
-- One call per table of the schema public: the list of names comes from the database itself.
SELECT table_name, count_rows(table_name) AS row_count
-- information_schema.tables lists every table; BASE TABLE excludes views.
FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
-- Alphabetical order, as on the page.
ORDER BY table_name;

-- ---- Step 5 — A name that tries to be two statements
-- The whole text is treated as ONE table name; no such table exists, so the allow-list stops it before anything runs.
SELECT count_rows('orders; DROP TABLE customers');

-- ---- Step 6 — The search box, written the unsafe way (for measurement only)
-- This function returns rows: RETURNS TABLE lists the columns of the result.
CREATE OR REPLACE FUNCTION find_product_unsafe(p_name TEXT)
-- Two output columns: the product name and its price.
RETURNS TABLE (product_name TEXT, price NUMERIC)
-- PL/pgSQL again.
LANGUAGE plpgsql
-- Opening of the body.
AS $$
-- One variable for the SQL text.
DECLARE
-- v_sql holds the glued statement.
  v_sql TEXT;
-- Start of the statements.
BEGIN
-- THE MISTAKE: the typed text is glued between two quote characters with ||, so whatever the user types becomes part of the SQL code.
  v_sql := 'SELECT p.name, p.unit_price FROM public.products AS p WHERE p.name = ''' || p_name || '''';
-- Show the statement that was produced.
  RAISE NOTICE 'Running: %', v_sql;
-- RETURN QUERY EXECUTE runs the text and returns its rows as the result of the function.
  RETURN QUERY EXECUTE v_sql;
-- End of the body.
END;
-- End of the text and of the statement.
$$;

-- ---- Step 7 — Unsafe version, harmless input
-- A normal product name: the glued text is a correct query and returns one row.
SELECT * FROM find_product_unsafe('Honey 500 g');

-- ---- Step 8 — Unsafe version, tricky input
-- The typed text is  x' OR '1'='1  (inside an SQL string each ' is written twice). It closes the quote and adds a condition that is always true.
SELECT COUNT(*) AS rows_returned FROM find_product_unsafe('x'' OR ''1''=''1');

-- ---- Step 9 — The safe version: a parameter for the value, %I for the name
-- The user may choose the sort column (a name) and type the start of a product name (a value).
CREATE OR REPLACE FUNCTION find_products(p_name_start TEXT, p_order_by TEXT DEFAULT 'name')
-- Same two output columns as before.
RETURNS TABLE (product_name TEXT, price NUMERIC)
-- PL/pgSQL.
LANGUAGE plpgsql
-- Opening of the body.
AS $$
-- Start of the statements.
BEGIN
-- Allow-list for the name: only two sort columns are permitted.
  IF p_order_by NOT IN ('name', 'unit_price') THEN
-- Anything else is refused with a clear message.
    RAISE EXCEPTION 'Sorting by "%" is not allowed', p_order_by;
-- End of the check.
  END IF;
-- The text has a placeholder, $1, for the value and %I for the column name; the typed text never becomes SQL code.
  RETURN QUERY EXECUTE format('SELECT p.name, p.unit_price FROM public.products AS p WHERE p.name ILIKE $1 ORDER BY %I', p_order_by)
-- USING sends the value separately; ILIKE with % at the end means 'starts with', ignoring capital letters.
    USING p_name_start || '%';
-- End of the body.
END;
-- End of the text and of the statement.
$$;

-- ---- Step 10 — Safe version, normal use
-- Products whose name starts with O, cheapest first.
SELECT * FROM find_products('O', 'unit_price');

-- ---- Step 11 — Safe version, tricky input
-- The same tricky text is now only a value: no product name starts with it, so no row comes back.
SELECT COUNT(*) AS rows_returned FROM find_products('x'' OR ''1''=''1');

-- ---- Step 12 — Safe version, a name that is not allowed
-- The sort column is checked against the allow-list before any SQL is built.
SELECT * FROM find_products('O', 'unit_price; DROP TABLE products');

-- ---- Step 13 — Side by side: glued text versus parameter
-- One row per method; each column counts the rows returned for one input.
SELECT 'glued text' AS method,
-- Harmless input with the unsafe function.
       (SELECT COUNT(*) FROM find_product_unsafe('Honey 500 g')) AS honey,
-- Tricky input with the unsafe function.
       (SELECT COUNT(*) FROM find_product_unsafe('x'' OR ''1''=''1')) AS tricky
-- UNION ALL stacks the second row under the first (Class 9).
UNION ALL
-- The same two inputs with the safe function.
SELECT 'parameter', (SELECT COUNT(*) FROM find_products('Honey 500 g')), (SELECT COUNT(*) FROM find_products('x'' OR ''1''=''1'));

-- ---- Step 14 — Remove the unsafe function
-- The measurement is done; an unsafe function must not stay in the database.
DROP FUNCTION find_product_unsafe(TEXT);
