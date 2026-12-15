# IT 505 · Class 10 · Example 4 — The producers' ranking: window functions keep every row and add a calculated column.
# Task: for the sales office of Mercadillo 505, rank the producers and the products of November 2026 (delivered and
# shipped orders), show each producer's share of the total, follow the daily revenue with a running total and a
# moving average, compare each month with the month before, and write the ranking to a file.
# Relation to the lecture: Each step is one sub-topic of Lesson 4. Real output, Python 3.13 and DuckDB 2.0.1;
# every number was checked against PostgreSQL 16.15.
# Abbreviations: CSV (Comma-Separated Values); SQL (Structured Query Language).
# Data: the Mercadillo 505 reference tables (fictional), exported as CSV files into the folder data/.
# Run: python l4_producer_ranking.py   (Python 3.10 or later, DuckDB: pip install duckdb). Writes producer_ranking_2026-11.csv.
# Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

# Import DuckDB: it runs SQL on CSV files from Python without any server.
import duckdb

# Open an in-memory database; the tables below exist only while the script runs.
con = duckdb.connect()
# Prices are money: read them as exact decimals with two digits after the point, as in PostgreSQL (Class 5).
EXACT = {"products": ", types = {'unit_price': 'DECIMAL(8,2)'}", "order_lines": ", types = {'unit_price': 'DECIMAL(8,2)'}"}
# Load the five tables we need from the CSV files of the reference database.
for name in ["orders", "order_lines", "products", "producers", "categories"]:
    # CREATE TABLE ... AS SELECT copies the file into a table; DuckDB detects the other column types from the values in the file.
    con.execute(f"CREATE TABLE {name} AS SELECT * FROM read_csv('data/{name}.csv'{EXACT.get(name, '')})")
# Every step uses the November lines of delivered and shipped orders, so they are kept once in a small table, nov_lines.
con.execute("CREATE TABLE nov_lines AS SELECT o.order_date, ol.product_id, ol.quantity, ol.quantity * ol.unit_price AS line_value "
            # A line belongs to an order; the date and the status are stored in orders.
            "FROM order_lines ol JOIN orders o ON o.order_id = ol.order_id "
            # November 2026, and only the orders that count as revenue: delivered or shipped.
            "WHERE o.order_date >= DATE '2026-11-01' AND o.status IN ('delivered', 'shipped')")


# A small helper that runs a query and prints its rows, so that each step stays short.
def show(sql, limit=20):
    # Run the query and keep the result.
    result = con.execute(sql)
    # The column names come from the result's description.
    cols = [d[0] for d in result.description]
    # Fetch all rows.
    rows = result.fetchall()
    # Print the header line.
    print("  " + " | ".join(cols))
    # Print at most `limit` rows.
    for r in rows[:limit]:
        # Each value is turned into text and the values are separated by a bar; Python's None is a database NULL.
        print("  " + " | ".join("NULL" if v is None else str(v) for v in r))
    # Return the rows so that the caller can test them.
    return rows


# Print the title of Step 1.
print("Step 1 — GROUP BY returns one row per group, a window function keeps every row: revenue per category, two ways")
# The query used by both versions: one row per product with its category and its November revenue.
PRODUCT_REVENUE = ("SELECT ca.name AS category, p.name AS product, SUM(n.quantity) AS units, SUM(n.line_value) AS revenue "
                   # Category to product to November line.
                   "FROM categories ca JOIN products p ON p.category_id = ca.category_id JOIN nov_lines n ON n.product_id = p.product_id "
                   # One row per product.
                   "GROUP BY ca.name, p.name")
# Version 1, GROUP BY: one row per category; the products are no longer visible.
rows = show(f"SELECT category, SUM(revenue) AS category_revenue FROM ({PRODUCT_REVENUE}) AS t GROUP BY category ORDER BY category_revenue DESC")
# Report the number of rows of version 1.
print(f"  GROUP BY returns {len(rows)} rows")
# Version 2, a window: SUM(...) OVER (PARTITION BY category) writes the category total next to every product row.
rows = show(f"SELECT category, product, revenue, SUM(revenue) OVER (PARTITION BY category) AS category_revenue FROM ({PRODUCT_REVENUE}) AS t "
            # Sorted so that the products of one category stay together.
            "ORDER BY category, revenue DESC", limit=5)
# Report the number of rows of version 2: every product is still there.
print(f"  ... the window version returns {len(rows)} rows: every product keeps its row")

# Print the title of Step 2.
print("\nStep 2 — OVER () with empty brackets: each producer's share of the November total")
# One row per producer with its November revenue, kept in a variable because Steps 2, 3 and 7 reuse it.
PRODUCER_REVENUE = ("SELECT pr.name AS producer, SUM(n.line_value) AS revenue "
                    # Producer to product to November line.
                    "FROM producers pr JOIN products p ON p.producer_id = pr.producer_id JOIN nov_lines n ON n.product_id = p.product_id "
                    # One row per producer.
                    "GROUP BY pr.name")
# SUM(revenue) OVER () adds up ALL rows of the result and repeats the total on every row; dividing gives the share.
rows = show(f"SELECT producer, revenue, SUM(revenue) OVER () AS total, ROUND(100 * revenue / SUM(revenue) OVER (), 1) AS percent "
            # Largest revenue first.
            f"FROM ({PRODUCER_REVENUE}) AS t ORDER BY revenue DESC", limit=5)
# Report how many producers the result has; the total column shows the same value on each of them.
print(f"  ... {len(rows)} producers; the total on every row is {rows[0][2]}")

# Print the title of Step 3.
print("\nStep 3 — three ways to number rows: ROW_NUMBER, RANK and DENSE_RANK on the units sold per product")
# All products, sorted by units sold, largest first; ROW_NUMBER also sorts by name, to decide the order of equal values.
show("SELECT product, units, ROW_NUMBER() OVER (ORDER BY units DESC, product) AS row_number, "
     # RANK gives equal values the same rank and then leaves a gap; DENSE_RANK leaves no gap.
     "RANK() OVER (ORDER BY units DESC) AS rank, DENSE_RANK() OVER (ORDER BY units DESC) AS dense_rank "
     # The product rows of Step 1.
     f"FROM ({PRODUCT_REVENUE}) AS t ORDER BY units DESC, product", limit=9)

# Print the title of Step 4.
print("\nStep 4 — PARTITION BY starts the ranking again in every category: products ranked by revenue inside their category")
# The ranking query, kept in a variable because the top-2 list below reuses it.
RANKED = ("SELECT category, product, revenue, RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS rank_in_category "
          # The product rows of Step 1.
          f"FROM ({PRODUCT_REVENUE}) AS t")
# Show one category in full: Pantry has eight products and two of them have exactly the same revenue.
show(f"SELECT product, revenue, rank_in_category FROM ({RANKED}) AS r WHERE category = 'Pantry' ORDER BY rank_in_category, product")
# A window function cannot be used in WHERE, so the ranking is a named step (Lesson 2) and the main query filters it.
rows = show(f"WITH ranked AS ({RANKED}) SELECT category, product, revenue, rank_in_category FROM ranked "
            # Keep the first two products of every category.
            "WHERE rank_in_category <= 2 ORDER BY category, rank_in_category", limit=4)
# Six categories with two products each.
print(f"  ... {len(rows)} rows: the two best products of each of the 6 categories")

# Print the title of Step 5.
print("\nStep 5 — a running total and a moving average: the revenue of each November day")
# One row per day, then two windows sorted by day.
DAILY = ("SELECT order_date AS day, SUM(line_value) AS revenue FROM nov_lines GROUP BY order_date")
# SUM(...) OVER (ORDER BY day) adds the rows from the first day up to the current one: the running total.
rows = show("SELECT day, revenue, SUM(revenue) OVER (ORDER BY day) AS running_total, "
            # The frame ROWS BETWEEN 6 PRECEDING AND CURRENT ROW holds the current row and the six rows before it.
            "CAST(AVG(revenue) OVER (ORDER BY day ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS DECIMAL(10,2)) AS average_7_rows "
            # The daily rows, in time order.
            f"FROM ({DAILY}) AS d ORDER BY day", limit=8)
# The last running total must be the November revenue of Class 9.
print(f"  ... {len(rows)} days with sales; the last running total is {rows[-1][2]}")

# Print the title of Step 6.
print("\nStep 6 — LAG reads the row before: each month compared with the month before")
# One row per month over the whole period (delivered and shipped orders), then LAG over the months in time order.
show("WITH monthly AS (SELECT EXTRACT(MONTH FROM o.order_date) AS month, SUM(ol.quantity * ol.unit_price) AS revenue "
     # Lines and their orders.
     "FROM order_lines ol JOIN orders o ON o.order_id = ol.order_id "
     # Delivered and shipped orders of all three months.
     "WHERE o.status IN ('delivered', 'shipped') GROUP BY EXTRACT(MONTH FROM o.order_date)) "
     # LAG(revenue) returns the revenue of the previous row; the first month has no previous row, so it gets NULL.
     "SELECT month, revenue, LAG(revenue) OVER (ORDER BY month) AS previous_month, "
     # The change in euros and in percent; NULLIF protects the division (Lesson 3).
     "revenue - LAG(revenue) OVER (ORDER BY month) AS change, "
     # The same change as a percentage of the previous month.
     "ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month)) / NULLIF(LAG(revenue) OVER (ORDER BY month), 0), 1) AS percent "
     # In time order.
     "FROM monthly ORDER BY month")
# A warning that belongs to the reading of the result: the data ends on 21 November.
print("  note: the data ends on 21 November 2026, so November is not a complete month")

# Print the title of Step 7.
print("\nStep 7 — write the producers' ranking to a CSV file for the sales office")
# The ranking: revenue, share, rank and running total of every producer.
RANKING = (f"SELECT RANK() OVER (ORDER BY revenue DESC) AS rank, producer, revenue, "
           # The share of the total and the cumulative revenue from the first producer down to this one.
           "ROUND(100 * revenue / SUM(revenue) OVER (), 1) AS percent, SUM(revenue) OVER (ORDER BY revenue DESC) AS running_total "
           # The producer rows of Step 2.
           f"FROM ({PRODUCER_REVENUE}) AS t ORDER BY revenue DESC")
# Show the first three and count all rows.
rows = show(RANKING, limit=3)
# COPY ... TO writes the result of the query to a file with a header line.
con.execute(f"COPY ({RANKING}) TO 'producer_ranking_2026-11.csv' (HEADER, DELIMITER ',')")
# Confirm the file name; open it in a spreadsheet or in DBeaver to check it.
print(f"  written: producer_ranking_2026-11.csv ({len(rows)} producers, 5 columns)")

# ====================================================================================================
# Step-by-step explanation (what each step did and why it matters)
# ====================================================================================================
# 1. Step 0 loads orders, order_lines, products, producers and categories from CSV, keeps the November lines of
#    delivered and shipped orders in a small table, and defines show(), which prints a result.
# 2. Step 1 computes revenue per category twice: GROUP BY returns 6 rows; SUM(…) OVER (PARTITION BY category)
#    keeps the 35 product rows and adds the category total to each.
# 3. Step 2 uses OVER () with empty brackets: the total 5,381.50 appears on each of the 15 producer rows, and the
#    share follows — Esparto Chinchón 13.7 per cent.
# 4. Step 3 numbers the products by units sold: three products with 34 units get 5, 6, 7 from ROW_NUMBER, 5, 5, 5
#    from RANK (next: 8) and 5, 5, 5 from DENSE_RANK (next: 6).
# 5. Step 4 adds PARTITION BY category: the ranking starts again in each category; Pantry shows two products at
#    rank 5; a named step keeps the top two of each category, 12 rows.
# 6. Step 5 computes the running total per day (5,381.50 on the last day) and the average of the current row and
#    the six rows before it.
# 7. Step 6 uses LAG to place the previous month next to each month: October +1,807.50 (+30.6 per cent), November
#    −2,334.50 (−30.3 per cent); September has no previous row, so LAG returns NULL.
# 8. Step 7 writes the producers' ranking — rank, producer, revenue, share, running total — to
#    producer_ranking_2026-11.csv.
