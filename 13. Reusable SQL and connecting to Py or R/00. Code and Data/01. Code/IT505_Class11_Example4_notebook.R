# ====================================================================================================
# IT 505 · Class 11 · Example 4 (R version) — The Monday chart for the owner
# Task: the same steps as the Python notebook, with DBI: connect, read the view, one chart, one statistic.
# Lecture link: Lesson 4 — From database to notebook. Lab link: Lab 3 Part E.
# Driver: RPostgres (recommended); the script falls back to RPostgreSQL automatically. Install: install.packages("RPostgres").
# All data are fictional. Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
# © 2026 Cyber.SoHo / Asen Grozdanov — educational use in IT 505 only.
# ====================================================================================================

# ---- Step 1 — Chunk 1 — load DBI
# DBI is R's common database interface: the same functions work for PostgreSQL, SQLite, DuckDB and others.
library(DBI)

# ---- Step 2 — Chunk 2 — connect without writing the password
# Pick the driver: RPostgres when it is installed (recommended), otherwise the older RPostgreSQL; both work with the same DBI functions.
drv <- if (requireNamespace("RPostgres", quietly = TRUE)) RPostgres::Postgres() else RPostgreSQL::PostgreSQL()
# dbConnect opens a connection with the chosen driver and the connection details below.
con <- dbConnect(drv,
# The database name.
                 dbname = Sys.getenv("PGDATABASE", "mercadillo"),
# The host: localhost on your own laptop.
                 host = Sys.getenv("PGHOST", "localhost"),
# The port, 5432 by default.
                 port = as.integer(Sys.getenv("PGPORT", "5432")),
# The user name.
                 user = Sys.getenv("PGUSER", "postgres"),
# The password comes from the environment variable PGPASSWORD, never from the script.
                 password = Sys.getenv("PGPASSWORD"))
# Confirm the connection without printing any secret.
cat("Connected to", dbGetQuery(con, "SELECT current_database()")[[1]], "\n")

# ---- Step 3 — Chunk 3 — read the view
# dbGetQuery sends the query and returns a data frame: the same three monthly rows as in Python.
monthly <- dbGetQuery(con, "SELECT month, orders, revenue FROM class11.v_monthly_revenue ORDER BY month")
# Make sure revenue is an ordinary number for the chart.
monthly$revenue <- as.numeric(monthly$revenue)
# Display it.
print(monthly)

# ---- Step 4 — Chunk 4 — one chart
# png() opens an image file; the chart is drawn into it.
png("IT505_Class11_monthly_revenue_R.png", width = 900, height = 520)
# barplot draws one bar per month, named by the month.
barplot(monthly$revenue, names.arg = format(as.Date(monthly$month), "%b %Y"), col = "#00928D",
# Title and axis label.
        main = "Mercadillo 505 - revenue per month (delivered or shipped)", ylab = "Revenue (EUR)")
# dev.off() closes the file, which writes it to disk.
invisible(dev.off())

# ---- Step 5 — Chunk 5 — one statistic, with a parameter
# sqlInterpolate fills the placeholder ?start with a correctly quoted value: the driver quotes it, nobody glues text by hand (Lesson 3).
sql <- sqlInterpolate(con, "SELECT o.order_id, SUM(ol.quantity * ol.unit_price) AS basket FROM public.orders o JOIN public.order_lines ol ON ol.order_id = o.order_id WHERE o.status IN ('delivered', 'shipped') AND o.order_date >= ?start GROUP BY o.order_id", start = "2026-09-01")
# dbGetQuery runs the finished statement and returns one row per order (with RPostgres you may also pass params = list(...)).
baskets <- dbGetQuery(con, sql)
# summary() gives the minimum, quartiles, median, mean and maximum.
print(summary(as.numeric(baskets$basket)))
# And the standard deviation.
cat("Standard deviation:", round(sd(as.numeric(baskets$basket)), 2), "\n")

# ---- Step 6 — Chunk 6 — disconnect
# Close the connection so the server can free it.
invisible(dbDisconnect(con))
