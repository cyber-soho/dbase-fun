# The five aggregate functions on the table sales

| function | returns | NULL values | works on | example | result on sales |
|---|---|---|---|---|---|
| COUNT(*) | number of rows | counted (it counts rows, not values) | any table | SELECT COUNT(*) FROM sales; | 1,937 |
| COUNT(column) | number of non-NULL values | skipped | any column | SELECT COUNT(quantity) FROM sales; | 1,927 |
| COUNT(DISTINCT column) | number of different non-NULL values | skipped | any column | SELECT COUNT(DISTINCT order_id) FROM sales; | 718 |
| SUM(column) | total of the values | skipped; empty set → NULL | numbers | SELECT SUM(quantity) FROM sales; | 3,820 |
| AVG(column) | sum ÷ number of non-NULL values | skipped (not counted as 0) | numbers | SELECT ROUND(AVG(quantity), 2) FROM sales; | 1.98 |
| MIN(column) | smallest value | skipped | numbers, dates, text | SELECT MIN(unit_price) FROM sales; | 1.20 |
| MAX(column) | largest value | skipped | numbers, dates, text | SELECT MAX(order_date) FROM sales; | 2026-11-21 |

IT 505 · Class 6 · Cyber.SoHo — results from PostgreSQL 16.15 on the table sales (fictional data). Terms: https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
