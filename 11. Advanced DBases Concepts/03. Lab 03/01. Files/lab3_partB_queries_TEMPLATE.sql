-- =====================================================================================
-- IT 505 · Fundamentals of Database Technologies · Lab 3 — Ask and Choose · Part B
-- Build 2 and home sprint — your three business questions on YOUR database (template)
-- Data: Mercadillo 505 reference database (fictional online market in Madrid; no real people).
-- Educational material — Cyber.SoHo / Asen Grozdanov. © 2026 Cyber.SoHo. All rights reserved.
-- Governed by the Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0):
-- https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
-- Every tool is open: PostgreSQL, DuckDB, SQLite (3.39 or later) or any other suitable DBMS (database management system) may be used.
-- =====================================================================================

-- Replace every ... with your own text. Keep the four comment blocks of each question: they are marked.
-- Your database: the one you built in Lab 1 (your own data), or the Mercadillo 505 reference database if you used it.
-- Data rule: fictional data, or open data whose licence you name below. Never personal data about real people.
-- Dataset and licence: ...
-- DBMS and version used (e.g. PostgreSQL 19.0, DuckDB 2.0.1): ...

-- =====================================================================================
-- QUESTION 1 — INNER JOIN across at least three tables
-- =====================================================================================
-- (a) Business question, in one sentence a manager would say: ...
-- (b) Join map:  tables = ... ; key pairs = ... = ... , ... = ... ; grain of the result (one row = ...) ...
--     Predicted number of rows: ...   (why: ...)
-- (c) The query:

-- (d) Check: actual number of rows = ... (equal to the prediction? if not, why?) ; first rows pasted in the report.
--     One sentence: what the business learns: ...

-- =====================================================================================
-- QUESTION 2 — Who or what is missing?  (LEFT JOIN ... WHERE right_key IS NULL)
-- =====================================================================================
-- (a) Business question: ...   (e.g. customers without an order in a month, products never sold, ...)
-- (b) Join map: kept table = ... ; optional table = ... ; key pair = ... ; conditions on the optional table go in ON: ...
--     Predicted number of rows: ...
-- (c) The query:

-- (d) Check: actual rows = ... ; the same query with the optional-table condition in WHERE returns ... rows, because ...
--     One sentence for the business: ...

-- =====================================================================================
-- QUESTION 3 — A summary across joined tables that counts the right thing
-- =====================================================================================
-- (a) Business question: ...
-- (b) Grain after the joins (one row = ...): ... ; what you count: ... ; COUNT(DISTINCT ...) needed? ... ; zeros needed (LEFT JOIN + COUNT(column))? ...
--     Predicted number of groups: ...
-- (c) The query:

-- (d) Check: reconciliation query (the groups add up to the total computed without grouping):

--     Result: ... = ...  ; one sentence for the business: ...
