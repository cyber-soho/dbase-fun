# Dialect notes — the same summaries in four databases

| topic | PostgreSQL | SQL Server (T-SQL) | DuckDB | MySQL |
|---|---|---|---|---|
| first N rows | LIMIT 5 | SELECT TOP 5 … | LIMIT 5 | LIMIT 5 |
| skip rows | LIMIT 2 OFFSET 3 | OFFSET 3 ROWS FETCH NEXT 2 ROWS ONLY | LIMIT 2 OFFSET 3 | LIMIT 3, 2 or LIMIT 2 OFFSET 3 |
| month of a date | EXTRACT(MONTH FROM d) | MONTH(d) or DATEPART(month, d) | EXTRACT(MONTH FROM d) | MONTH(d) or EXTRACT(MONTH FROM d) |
| alias in HAVING | refused | refused | accepted | accepted |
| alias in WHERE | refused | refused | accepted | refused |
| column neither grouped nor aggregated | error | error | error | error with ONLY_FULL_GROUP_BY (default since 5.7) |

IT 505 · Class 6 · Cyber.SoHo — results from PostgreSQL 16.15 on the table sales (fictional data). Terms: https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
