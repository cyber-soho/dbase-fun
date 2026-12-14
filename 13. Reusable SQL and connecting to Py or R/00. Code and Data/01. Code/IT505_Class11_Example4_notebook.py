# ====================================================================================================
# IT 505 · Class 11 · Example 4 — The Monday chart for the owner (Python)
# Task: connect to PostgreSQL without writing the password in the file, read the view v_monthly_revenue,
#       draw one chart, compute one statistic of the basket size, and export a November slice for Lab 3 Part F.
# Lecture link: Lesson 4 — From database to notebook. Lab link: Lab 3 Part E (connect, one chart, one statistic).
# Run it after Example 1 (the view must exist). Each block below is one notebook cell.
# Requirements: pip install pandas sqlalchemy psycopg2-binary matplotlib
# All data are fictional. Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
# © 2026 Cyber.SoHo / Asen Grozdanov — educational use in IT 505 only.
# ====================================================================================================

# ---- Step 1 — Cell 1 — import the libraries
# os gives access to environment variables, where the password will come from.
import os
# getpass asks for a password without showing it on the screen and without storing it in the notebook.
import getpass
# create_engine builds the object that opens connections; text marks a string as an SQL statement with named parameters.
from sqlalchemy import create_engine, text
# URL builds the connection address piece by piece, so special characters in a password cannot break it.
from sqlalchemy.engine import URL
# pandas holds query results as data frames (tables in memory with named columns).
import pandas as pd
# matplotlib draws the chart.
import matplotlib
# The Agg back end draws into files; in JupyterLab you can delete this line and the chart appears under the cell.
matplotlib.use("Agg")
# pyplot is matplotlib's drawing interface, usually imported as plt.
import matplotlib.pyplot as plt

# ---- Step 2 — Cell 2 — the password stays out of the notebook
# First choice: an environment variable called PGPASSWORD, set outside the notebook (PostgreSQL's own tools use the same name).
password = os.environ.get("PGPASSWORD")
# If the variable is not set, ask for the password once; it lives only in memory while the notebook runs.
if password is None:
# getpass shows a password box; the typed characters are hidden and never saved in the file.
    password = getpass.getpass("PostgreSQL password: ")
# Show only WHERE the password came from, never the password itself.
print("Password source:", "environment variable" if os.environ.get("PGPASSWORD") is not None else "typed at the prompt")

# ---- Step 3 — Cell 3 — the five connection details
# URL.create assembles driver, user, password, host, port and database into one connection address.
url = URL.create(
# postgresql+psycopg2: the database is PostgreSQL and the driver is psycopg2.
    "postgresql+psycopg2",
# The user name; the default postgres is the administrator created at installation (a read-only role is better at work).
    username=os.environ.get("PGUSER", "postgres"),
# The password read in cell 2.
    password=password,
# The host: localhost when PostgreSQL runs on your own laptop.
    host=os.environ.get("PGHOST", "localhost"),
# The port: 5432 is PostgreSQL's default.
    port=int(os.environ.get("PGPORT", "5432")),
# The database that holds the reference tables.
    database=os.environ.get("PGDATABASE", "mercadillo"),
# Closing bracket of URL.create.
)
# The engine opens connections on demand with these details.
engine = create_engine(url)
# render_as_string hides the password (it prints ***), so it is safe to display the address.
print(url.render_as_string(hide_password=True))

# ---- Step 4 — Cell 4 — let the database do the heavy work
# The view from Example 1 already joins, filters and sums 1,927 order lines; only 3 rows travel to the notebook.
monthly = pd.read_sql(text("SELECT month, orders, revenue FROM class11.v_monthly_revenue ORDER BY month"), engine)
# PostgreSQL returns exact decimals; the chart needs ordinary floating-point numbers.
monthly["revenue"] = monthly["revenue"].astype(float)
# Turn the dates into pandas dates so that we can format the month names.
monthly["month"] = pd.to_datetime(monthly["month"])
# Display the data frame: three rows, three columns.
print(monthly)

# ---- Step 5 — Cell 5 — one chart
# A figure of 7 by 4 inches with one set of axes.
fig, ax = plt.subplots(figsize=(7, 4))
# One bar per month, in the course's teal colour (a saturated teal that stays readable for colour-blind readers).
bars = ax.bar(monthly["month"].dt.strftime("%b %Y"), monthly["revenue"], color="#00928D")
# Write each amount above its bar.
ax.bar_label(bars, labels=[f"{v:,.2f} €" for v in monthly["revenue"]])
# A title that says what the reader sees, including the business rule.
ax.set_title("Mercadillo 505 — revenue per month (delivered or shipped orders)")
# Name the unit of the vertical axis.
ax.set_ylabel("Revenue (€)")
# Leave room above the tallest bar for its label.
ax.set_ylim(0, monthly["revenue"].max() * 1.15)
# Save the chart as an image file for the report.
fig.savefig("IT505_Class11_monthly_revenue.png", dpi=150, bbox_inches="tight")
# Confirm what was written.
print("Chart saved:", "IT505_Class11_monthly_revenue.png")

# ---- Step 6 — Cell 6 — one statistic: the size of a basket
# One row per order with its total (the basket); :start is a named parameter, so the date is a value, never glued text.
baskets = pd.read_sql(text(
# The query: order number, payment method and the sum of its lines.
    "SELECT o.order_id, o.payment_method, SUM(ol.quantity * ol.unit_price) AS basket "
# The same two tables as the view.
    "FROM public.orders AS o JOIN public.order_lines AS ol ON ol.order_id = o.order_id "
# Same business rule, and the date filter through the parameter :start.
    "WHERE o.status IN ('delivered', 'shipped') AND o.order_date >= :start "
# One row per order.
    "GROUP BY o.order_id, o.payment_method"),
# The value of :start travels separately from the SQL text (Lesson 3).
    engine, params={"start": "2026-09-01"})
# Exact decimals to floats for the statistics.
baskets["basket"] = baskets["basket"].astype(float)
# describe() gives count, mean, standard deviation, minimum, quartiles and maximum in one call.
print(baskets["basket"].describe().round(2))

# ---- Step 7 — Cell 7 — the same statistic per payment method
# groupby + agg: number of orders, mean basket and median basket for each payment method.
per_method = baskets.groupby("payment_method")["basket"].agg(["count", "mean", "median"]).round(2)
# Largest group first.
print(per_method.sort_values("count", ascending=False))

# ---- Step 8 — Cell 8 — a November slice for Lab 3 Part F
# Every order line of November with the product and its category: the slice that tomorrow's non-relational track will load.
november = pd.read_sql(text(
# Columns of the slice.
    "SELECT o.order_id, o.order_date, o.customer_id, p.name AS product, c.name AS category, ol.quantity, ol.unit_price "
# Four tables joined, as in the materialized view.
    "FROM public.orders AS o JOIN public.order_lines AS ol ON ol.order_id = o.order_id "
# Products and categories give readable names.
    "JOIN public.products AS p ON p.product_id = ol.product_id JOIN public.categories AS c ON c.category_id = p.category_id "
# Two parameters: the first day of November and the first day of December.
    "WHERE o.order_date >= :start AND o.order_date < :end ORDER BY o.order_id, p.name"),
# Both values travel as parameters.
    engine, params={"start": "2026-11-01", "end": "2026-12-01"})
# CSV for spreadsheets and for any tool.
november.to_csv("mercadillo505_november_slice.csv", index=False)
# JSON Lines: one JSON document per line, the shape document databases load (Class 12).
november.to_json("mercadillo505_november_slice.jsonl", orient="records", lines=True, date_format="iso")
# Report the size of the slice.
print(len(november), "order lines exported for Lab 3 Part F")

# ---- Step 9 — Cell 9 — close the connections
# dispose() closes every connection the engine opened; the server can free them at once.
engine.dispose()
# A last line, so the notebook shows that it finished.
print("Done — connections closed.")
