# IT 505 · Class 9 · Example 1 — Saturday's delivery sheet, joined by hand and then in SQL.
# Task: give the courier, for each order of Saturday 21 November 2026, the customer's name and town.
# The order numbers live in orders.csv, the names and towns in customers.csv: two tables, one fact.
# Relation to the lecture: It is the definition of 1.5 made visible: Cartesian product (Step 3), filter by the
# join condition (Step 4), a key search for one order (Step 5), the same join in SQL (Structured Query Language)
# (Step 6) and the forgotten condition (Step 7). Real output, Python 3.13 and DuckDB 2.0.1.
# Abbreviations: SQL (Structured Query Language); CSV (Comma-Separated Values).
# Data: the Mercadillo 505 reference tables (fictional), exported as CSV files into the folder data/.
# Run: python l1_join_by_hand.py   (Python 3.10 or later; DuckDB for Steps 6 and 7: pip install duckdb)
# Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

# Import the csv module of the standard library; it reads comma-separated files correctly, quoted values included.
import csv
# Import DuckDB, the file-based database of Class 2, to run the same join in SQL at the end.
import duckdb

# The folder that holds orders.csv and customers.csv; change it if you saved the files elsewhere.
DATA = "data/"

# Print the title of Step 1 so that the output can be read step by step.
print("Step 1 — the seven orders of Saturday 21 November 2026")
# Open orders.csv as UTF-8 text, because names in the course data contain accents (í, é, ñ).
with open(DATA + "orders.csv", encoding="utf-8") as f:
    # DictReader turns each line into a dictionary keyed by the header; the condition keeps Saturday's orders only.
    orders = [row for row in csv.DictReader(f) if row["order_date"] == "2026-11-21"]
# Go through the seven orders one by one.
for o in orders:
    # Show the order number and the customer number it stores: customer_id is the foreign key.
    print(f"  {o['order_id']}  customer_id = {o['customer_id']}")

# Print the title of Step 2.
print("\nStep 2 — the customers table")
# Open customers.csv the same way.
with open(DATA + "customers.csv", encoding="utf-8") as f:
    # list() keeps every customer, because we do not know yet which ones we will need.
    customers = list(csv.DictReader(f))
# Report how many customers there are.
print(f"  {len(customers)} customers; the first three:")
# Show the first three rows to see the columns: customer_id is the primary key of this table.
for c in customers[:3]:
    # :>3 right-aligns the number on three characters so that the columns line up.
    print(f"  customer_id = {c['customer_id']:>3}  {c['name']}, {c['city']}")

# Print the title of Step 3.
print("\nStep 3 — every order meets every customer (the Cartesian product)")
# Two nested loops build every possible pair (order, customer): this is what a join starts from in theory.
pairs = [(o, c) for o in orders for c in customers]
# 7 orders times 154 customers: the number of pairs is the product of the two row counts.
print(f"  {len(orders)} orders x {len(customers)} customers = {len(pairs)} pairs")

# Print the title of Step 4.
print("\nStep 4 — keep only the pairs where the foreign key equals the primary key")
# The join condition orders.customer_id = customers.customer_id keeps the pairs that describe the same customer.
sheet = [(o, c) for (o, c) in pairs if o["customer_id"] == c["customer_id"]]
# Report how many pairs survive the condition.
print(f"  {len(sheet)} pairs pass the condition orders.customer_id = customers.customer_id")
# Print the delivery sheet: one line per surviving pair.
for o, c in sheet:
    # :<15 left-aligns the name on fifteen characters so that the towns form a column.
    print(f"  {o['order_id']}  {c['name']:<15} {c['city']}")

# Print the title of Step 5.
print("\nStep 5 — how one order finds its customer: compare keys until they are equal")
# Take the first Saturday order as the example.
first = orders[0]
# A counter of comparisons, to see how much work a search without an index does.
checked = 0
# Look at the customers one after the other.
for c in customers:
    # Count this comparison.
    checked += 1
    # Test the join condition for this one pair.
    if c["customer_id"] == first["customer_id"]:
        # customer_id is a primary key, so at most one customer can match: report it.
        print(f"  {first['order_id']} matched customer_id {c['customer_id']} ({c['name']}) after {checked} comparisons")
        # Stop: no other customer can have the same primary key.
        break

# Print the title of Step 6.
print("\nStep 6 — the same delivery sheet in SQL (DuckDB reads the CSV files directly)")
# Open an in-memory DuckDB database; nothing is written to disk.
con = duckdb.connect()
# The SQL is written one clause per line; the list is joined with spaces into one statement.
sql = " ".join([
    # SELECT names the three columns of the sheet; o and c are the aliases given in FROM and JOIN.
    "SELECT o.order_id, c.name, c.city",
    # FROM reads the orders file where it lies; AS o gives it the short name o.
    f"FROM read_csv('{DATA}orders.csv') AS o",
    # JOIN ... ON states the join condition: the order's foreign key equals the customer's primary key.
    f"JOIN read_csv('{DATA}customers.csv') AS c ON o.customer_id = c.customer_id",
    # WHERE keeps Saturday's orders; DATE '...' makes the text a real date.
    "WHERE o.order_date = DATE '2026-11-21'",
    # ORDER BY sorts the sheet by order number, like the list of Step 4.
    "ORDER BY o.order_id",
# Close the list of clauses.
])
# Run the query and fetch all rows as Python tuples.
rows = con.execute(sql).fetchall()
# Print each row returned by DuckDB.
for r in rows:
    # A tuple prints as (order_id, name, city).
    print("  ", r)
# Compare the hand-made sheet with the SQL result, order by order and name by name.
same = [(o["order_id"], c["name"]) for o, c in sheet] == [(r[0], r[1]) for r in rows]
# True means the join done by hand and the join done by the database agree.
print(f"  Same result as the hand-made join: {same}")

# Print the title of Step 7.
print("\nStep 7 — the same query with the join condition forgotten")
# A comma between two tables and no condition: every Saturday order is paired with every customer.
count = con.execute(f"SELECT COUNT(*) FROM read_csv('{DATA}orders.csv') AS o, read_csv('{DATA}customers.csv') AS c WHERE o.order_date = DATE '2026-11-21'").fetchone()[0]
# The count is the Cartesian product of Step 3, not the delivery sheet.
print(f"  {count} rows — every Saturday order is paired with every customer")

# ====================================================================================================
# Step-by-step explanation (what each step did and why it matters)
# ====================================================================================================
# 1. Step 0 imports csv (reads the files) and duckdb (runs SQL), and names the data folder.
# 2. Step 1 reads orders.csv and keeps the seven orders of 21 November; each shows the customer number it stores,
#    the foreign key.
# 3. Step 2 reads all 154 customers; customer_id is the primary key.
# 4. Step 3 pairs every order with every customer: 7 × 154 = 1,078 pairs, the Cartesian product.
# 5. Step 4 keeps the pairs where orders.customer_id equals customers.customer_id: 7 pairs, the delivery sheet.
# 6. Step 5 shows the search for one order: 131 comparisons until customer 131 is found. A database with an index
#    on the key finds it directly.
# 7. Step 6 writes the same join in SQL; DuckDB reads the CSV files where they lie and returns the same 7 rows
#    (True).
# 8. Step 7 forgets the condition: 1,078 rows, exactly the product of Step 3.
