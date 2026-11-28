# IT 505 · Class 6 · Example 4 — The one-page report, automated.
# Needs Python 3.10+, duckdb (2.0 tested) and matplotlib:  pip install duckdb matplotlib
# Run it in the folder that contains class06_sales.csv:  python ex4_one_page_report.py
# Every SQL statement in this file also runs unchanged in PostgreSQL, where the same numbers were obtained.
# Each comment line explains the code line directly under it; inside the SQL text the comments start with --.

# Step 1. duckdb is the file-based database of Class 2; inside Python it runs SQL on files and tables.
import duckdb
# matplotlib draws the chart; 'Agg' draws into a file, without opening a window.
import matplotlib
# Select the file-only drawing back end before pyplot is imported.
matplotlib.use("Agg")
# pyplot is the part of matplotlib that makes figures.
import matplotlib.pyplot as plt
# connect() with no file name opens a database in memory: nothing is written to disk.
con = duckdb.connect()
# Print the engine version, so that the output says which software produced the numbers.
print("=== 1. DuckDB", con.execute("SELECT version()").fetchone()[0], "connected")

# Step 2. read_csv reads the file; the types are given so that prices are exact decimals and dates are dates.
con.execute("""CREATE TABLE sales AS SELECT * FROM read_csv('class06_sales.csv', header = true,
       -- unit_price as DECIMAL(8,2) like NUMERIC(8,2) in PostgreSQL; quantity as INTEGER; order_date as DATE.
            types = {'unit_price': 'DECIMAL(8,2)', 'quantity': 'INTEGER', 'order_date': 'DATE'})""")
# Count the rows to prove that the whole file was loaded: 1,937 lines are expected.
print("=== 2. sales:", con.execute("SELECT COUNT(*) FROM sales").fetchone()[0], "rows loaded")

# Step 3. The definition of revenue, written once and reused by every query: lines of delivered or shipped orders.
KEPT = "status IN ('delivered', 'shipped')"
# Print the definitions; they belong in the report itself, not only in the analyst's head.
print("=== 3. Definitions: revenue = SUM(unit_price * quantity) WHERE", KEPT, "| order = one order_id | basket = revenue / orders")

# Step 4. One summary query, one row: orders, customers, units, revenue and average basket.
HEADLINE = f"""SELECT COUNT(DISTINCT order_id) AS orders, COUNT(DISTINCT customer_email) AS customers,
       -- Units and revenue are sums; the basket divides the revenue by the number of orders and keeps two decimals.
       SUM(quantity) AS units, SUM(unit_price * quantity) AS revenue, ROUND(SUM(unit_price * quantity) / COUNT(DISTINCT order_id), 2) AS avg_basket
       -- The definition becomes the WHERE condition.
FROM sales WHERE {KEPT}"""
# fetchone() returns the single row of a summary query as a Python tuple.
head = con.execute(HEADLINE).fetchone()
# Print the five numbers with their names.
print("=== 4. Headline: orders", head[0], "| customers", head[1], "| units", head[2], "| revenue", head[3], "| avg basket", head[4])

# Step 5. Group by year and month: safe even when the data covers several years.
MONTHLY = f"""SELECT EXTRACT(YEAR FROM order_date) AS year, EXTRACT(MONTH FROM order_date) AS month,
       -- Orders and revenue of each month.
       COUNT(DISTINCT order_id) AS orders, SUM(unit_price * quantity) AS revenue
       -- Same definition, then the two grouping expressions, then calendar order.
FROM sales WHERE {KEPT} GROUP BY EXTRACT(YEAR FROM order_date), EXTRACT(MONTH FROM order_date) ORDER BY year, month"""
# fetchall() returns every result row as a list of tuples.
months = con.execute(MONTHLY).fetchall()
# Print one line per month; November has only 21 days of data.
print("=== 5. Per month:", [(int(m[1]), m[2], float(m[3])) for m in months])

# Step 6. One row per category, largest revenue first.
CATEGORIES = f"""SELECT category, COUNT(DISTINCT order_id) AS orders, SUM(unit_price * quantity) AS revenue
       -- Same definition, grouped by category, sorted by the alias (allowed: ORDER BY runs after SELECT).
FROM sales WHERE {KEPT} GROUP BY category ORDER BY revenue DESC"""
# Run it and keep all six rows.
cats = con.execute(CATEGORIES).fetchall()
# Print category, orders and revenue.
print("=== 6. Per category:", [(c[0], c[1], float(c[2])) for c in cats])

# Step 7. A top-N query: revenue per product, sorted from the largest, first five rows.
TOP5 = f"""SELECT product, SUM(quantity) AS units, SUM(unit_price * quantity) AS revenue
       -- product breaks ties, so the list is the same at every run.
FROM sales WHERE {KEPT} GROUP BY product ORDER BY revenue DESC, product LIMIT 5"""
# Run it.
top = con.execute(TOP5).fetchall()
# Print the five products with units and revenue.
print("=== 7. Top 5:", [(t[0], t[1], float(t[2])) for t in top])

# Step 8. Control total: the months must add up to the headline revenue.
sum_months = sum(m[3] for m in months)
# The categories must add up to the same total.
sum_cats = sum(c[2] for c in cats)
# assert stops the script with an error if a check fails: no chart is produced from wrong numbers.
assert sum_months == head[3] == sum_cats, "the breakdowns do not add up to the headline"
# Orders per month add up to the headline orders, because every order has one date.
assert sum(m[2] for m in months) == head[0]
# Orders per category do NOT add up: one order can contain several categories. This is expected, not an error.
overlap = sum(c[1] for c in cats)
# Print the three checks and the overlap.
print("=== 8. Checks: months", float(sum_months), "= categories", float(sum_cats), "= headline", float(head[3]), "OK | orders per category", overlap, ">", head[0], "(overlap expected)")

# Step 9. One figure with two bar charts side by side: revenue per month and revenue per category.
fig, (a, b) = plt.subplots(1, 2, figsize=(11, 4))
# Left chart: one bar per month, labelled with the month name; November is marked as incomplete.
a.bar(["Sep", "Oct", "Nov*"], [float(m[3]) for m in months], color="#0E7C7B")
# Title of the left chart.
a.set_title("Revenue per month (EUR) — *Nov: 21 days")
# Right chart: horizontal bars, one per category, largest at the top.
b.barh([c[0] for c in cats][::-1], [float(c[2]) for c in cats][::-1], color="#B5440C")
# Title of the right chart.
b.set_title("Revenue per category (EUR)")
# Make room for the labels.
fig.tight_layout()
# Write the chart to a PNG file next to the script.
fig.savefig("class06_report_chart.png", dpi=150)
# Confirm where the chart was saved.
print("=== 9. Chart saved: class06_report_chart.png")
