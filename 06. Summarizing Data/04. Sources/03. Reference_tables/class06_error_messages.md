# The three most common error messages of Class 6 (PostgreSQL 16.15, real text)

| error message | cause | fix | lesson |
|---|---|---|---|
| column "sales.product" must appear in the GROUP BY clause or be used in an aggregate function | a column in SELECT is neither grouped nor aggregated | add it to GROUP BY, remove it, or aggregate it (e.g. COUNT(DISTINCT product)) | 2 |
| aggregate functions are not allowed in WHERE | a condition on an aggregate written in WHERE (groups do not exist yet) | move the condition to HAVING | 3 |
| column "orders" does not exist | an alias used in WHERE or HAVING (created later, in SELECT), or a misspelled name | repeat the expression; check the spelling | 3 |
| LIMIT #,# syntax is not supported | MySQL form LIMIT 3, 2 | write LIMIT 2 OFFSET 3 | 3 |

IT 505 · Class 6 · Cyber.SoHo — results from PostgreSQL 16.15 on the table sales (fictional data). Terms: https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
