# IT 505 · Class 9 · Example 4 — The producers' November statement: join first, then group, and count the right thing.
# Task: for the finance office, one row per producer with November lines, orders, units and revenue
# (delivered and shipped orders only), every producer listed even with zero sales, and the totals proved.
# Relation to the lecture: Each step is one sub-topic of Lesson 4. Real output, Python 3.13 and DuckDB 2.0.1;
# every number was checked against PostgreSQL 16.15.
# Abbreviations: CSV (Comma-Separated Values); SQL (Structured Query Language).
# Data: the Mercadillo 505 reference tables (fictional), exported as CSV files into the folder data/.
# Run: python l4_producer_statement.py   (Python 3.10 or later, DuckDB: pip install duckdb). Writes statement_2026-11.csv.
# Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

# Import DuckDB: it runs SQL on CSV files from Python without any server.
import duckdb

# Open an in-memory database; the tables below exist only while the script runs.
con = duckdb.connect()
# Prices are money: read them as exact decimals with two digits after the point, as in PostgreSQL (Class 5).
EXACT = {"products": ", types = {'unit_price': 'DECIMAL(8,2)'}", "order_lines": ", types = {'unit_price': 'DECIMAL(8,2)'}"}
# Load the five tables we need from the CSV files of the reference database.
for name in ["customers", "orders", "order_lines", "products", "producers"]:
    # CREATE TABLE ... AS SELECT copies the file into a table; DuckDB guesses the other column types by itself.
    con.execute(f"CREATE TABLE {name} AS SELECT * FROM read_csv('data/{name}.csv'{EXACT.get(name, '')})")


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
        # Each value is turned into text and the values are separated by a bar.
        print("  " + " | ".join(str(v) for v in r))
    # Return the rows so that the caller can test them.
    return rows


# Print the title of Step 1.
print("Step 1 — the mistake: 'how many customers per city?' answered after a join")
# Joining customers to orders repeats each customer once per order; COUNT(*) then counts orders, not customers.
show("SELECT c.city, COUNT(*) AS rows_after_join, COUNT(DISTINCT c.customer_id) AS customers "
     # One group per city.
     "FROM customers c JOIN orders o ON o.customer_id = c.customer_id GROUP BY c.city ORDER BY customers DESC", limit=3)

# Print the title of Step 2.
print("\nStep 2 — why: one order with three lines appears three times after the join")
# Order M505-1020 has three lines; every column of the order is repeated on each of them.
show("SELECT o.order_id, o.order_date, ol.product_id, ol.quantity "
     # The join from orders to order_lines is one-to-many: one order, many lines.
     "FROM orders o JOIN order_lines ol ON ol.order_id = o.order_id WHERE o.order_id = 'M505-1020'")
# Counting rows here would count this one order three times; COUNT(DISTINCT order_id) counts it once.
show("SELECT COUNT(*) AS rows_counted, COUNT(DISTINCT o.order_id) AS orders_counted "
     # The same join, the same order.
     "FROM orders o JOIN order_lines ol ON ol.order_id = o.order_id WHERE o.order_id = 'M505-1020'")

# Print the title of Step 3.
print("\nStep 3 — join first, then group: the November statement per producer")
# The statement query, kept in a variable because Step 5 reuses it to write the file.
STATEMENT = (
    # Producer name, then the four measures; COUNT(DISTINCT ...) counts each order once even if it has two of the producer's products.
    "SELECT pr.name AS producer, COUNT(*) AS lines, COUNT(DISTINCT o.order_id) AS orders, "
    # SUM of quantity gives units; SUM of quantity times the price paid gives revenue.
    "SUM(ol.quantity) AS units, SUM(ol.quantity * ol.unit_price) AS revenue "
    # Four tables: producers to products to order lines to orders.
    "FROM producers pr JOIN products p ON p.producer_id = pr.producer_id "
    # Each line of a product, and the order the line belongs to.
    "JOIN order_lines ol ON ol.product_id = p.product_id JOIN orders o ON o.order_id = ol.order_id "
    # November, and only orders that bring money: delivered or shipped.
    "WHERE o.order_date >= DATE '2026-11-01' AND o.status IN ('delivered', 'shipped') "
    # One row per producer, largest revenue first.
    "GROUP BY pr.name ORDER BY revenue DESC")
# Show the first five rows of the statement.
rows = show(STATEMENT, limit=5)
# Report how many producers appear in the statement.
print(f"  ... {len(rows)} producers in total")

# Print the title of Step 4.
print("\nStep 4 — prove the totals: the sum of the producers' revenue must equal the revenue of all November lines")
# Add up the revenue column of the statement in Python.
from_statement = sum(r[4] for r in rows)
# Compute the same total directly from the lines, with no grouping at all.
direct = con.execute("SELECT SUM(ol.quantity * ol.unit_price) FROM order_lines ol JOIN orders o ON o.order_id = ol.order_id "
                     # The same filter as the statement.
                     "WHERE o.order_date >= DATE '2026-11-01' AND o.status IN ('delivered', 'shipped')").fetchone()[0]
# The two numbers must be identical; if they were not, a join would have repeated or lost lines.
print(f"  statement total = {from_statement}   direct total = {direct}   equal: {from_statement == direct}")
# The orders column does NOT add up to the number of orders, because one order can contain several producers' products.
n_orders = con.execute("SELECT COUNT(*) FROM orders WHERE order_date >= DATE '2026-11-01' AND status IN ('delivered', 'shipped')").fetchone()[0]
# Show both numbers to make the difference visible.
print(f"  sum of the orders column = {sum(r[2] for r in rows)}   November orders = {n_orders}  (an order is counted once per producer in it)")

# Print the title of Step 5.
print("\nStep 5 — every producer, even with zero: Saturday 21 November, INNER JOIN against LEFT JOIN")
# First keep Saturday's lines in a small table: the date lives in orders, two tables away from producers.
con.execute("CREATE TABLE saturday_lines AS SELECT ol.* FROM order_lines ol JOIN orders o ON o.order_id = ol.order_id "
            # Only the lines of orders placed that day.
            "WHERE o.order_date = DATE '2026-11-21'")
# With INNER JOIN, producers who sold nothing that day have no line and disappear from the result.
show("SELECT COUNT(DISTINCT pr.producer_id) AS producers_listed FROM producers pr "
     # Producer to product to Saturday line, all inner joins.
     "JOIN products p ON p.producer_id = pr.producer_id JOIN saturday_lines sl ON sl.product_id = p.product_id")
# With LEFT JOIN every producer stays; COUNT(column) ignores the NULLs and COALESCE turns an empty sum (NULL) into 0.
show("SELECT pr.name AS producer, COUNT(sl.product_id) AS lines, COALESCE(SUM(sl.quantity * sl.unit_price), 0) AS revenue "
     # Producers on the left; a producer without products would also stay.
     "FROM producers pr LEFT JOIN products p ON p.producer_id = pr.producer_id "
     # Saturday's lines on the right: a product with no line that day gets NULL here.
     "LEFT JOIN saturday_lines sl ON sl.product_id = p.product_id "
     # One row per producer; the producers with sales first.
     "GROUP BY pr.name ORDER BY revenue DESC, pr.name", limit=7)

# Print the title of Step 6.
print("\nStep 6 — write the November statement to a CSV file for the finance office")
# COPY ... TO writes the result of the query to a file with a header line.
con.execute(f"COPY ({STATEMENT}) TO 'statement_2026-11.csv' (HEADER, DELIMITER ',')")
# Confirm the file name; open it in a spreadsheet or in DBeaver to check it.
print("  written: statement_2026-11.csv (15 producers, 5 columns)")

# ====================================================================================================
# Step-by-step explanation (what each step did and why it matters)
# ====================================================================================================
# 1. Step 0 loads customers, orders, order_lines, products and producers from CSV, reading prices as exact
#    decimals, and defines show(), which prints a result.
# 2. Step 1 counts rows per town after customers JOIN orders: Madrid 370 rows but 84 distinct customers.
# 3. Step 2 shows order M505-1020: three rows after the join; COUNT(*) = 3, COUNT(DISTINCT order_id) = 1.
# 4. Step 3 joins producers → products → order_lines → orders, filters November and delivered or shipped, groups
#    by producer: 15 rows; Esparto Chinchón first with 737.00.
# 5. Step 4 proves the total (5,381.50 = 5,381.50) and shows why the orders column adds up to 463 while there
#    were 182 orders.
# 6. Step 5 keeps Saturday's lines in a small table, then lists producers: INNER JOIN 5, LEFT JOIN 15 with zeros
#    from COUNT(column) and COALESCE.
# 7. Step 6 writes the November statement to statement_2026-11.csv for the finance office.
