# Written order and logical processing order of a query

| clause | written position | processing position | what it does | may use a SELECT alias (PostgreSQL) |
|---|---|---|---|---|
| SELECT | 1 | 5 | computes the columns of the result; creates the aliases | — |
| FROM | 2 | 1 | names the table | no |
| WHERE | 3 | 2 | removes rows (one row at a time) | no |
| GROUP BY | 4 | 3 | makes the groups | accepted as an extension; repeat the expression |
| HAVING | 5 | 4 | removes groups (by an aggregate) | no — column does not exist |
| ORDER BY | 6 | 6 | sorts the result | yes |
| LIMIT / OFFSET | 7 | 7 | keeps the first rows / skips rows | — |

IT 505 · Class 6 · Cyber.SoHo — results from PostgreSQL 16.15 on the table sales (fictional data). Terms: https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
