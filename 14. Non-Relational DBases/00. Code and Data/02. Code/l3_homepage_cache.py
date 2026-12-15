# IT 505 · Class 12 · Example 3 — The home page in milliseconds: a key-value store (Valkey) next to the relational database.
# Task: Mercadillo 505's home page shows 'Best sellers of the week', a visit counter, each visitor's shopping cart and a live
# leaderboard. The script computes the best sellers ONCE with SQL, keeps the answer in Valkey with an expiry time, counts
# visits with INCR, stores a cart that disappears after 30 minutes, updates a leaderboard, and shows the limit of key-value
# stores: they find a value by its key, but they cannot search inside the values.
# Data: the reference tables orders.csv, order_lines.csv and products.csv in a folder data/ next to the script (fictional data).
# Run: pip install duckdb valkey fakeredis, then python l3_homepage_cache.py. With a Valkey server on localhost:6379 the script
# uses it; without one it uses fakeredis, an in-memory stand-in that answers the same commands (the course installs no server).
# Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

# json turns the Python list of best sellers into text, because a key-value store keeps a value as a string of bytes.
import json
# time.sleep waits a few seconds, so that we can watch a key expire.
import time
# duckdb runs SQL on the CSV files where they lie, the 'source of truth' of this example.
import duckdb
# valkey is the official Python client of Valkey (the same commands as Redis 7.2, from which Valkey started in 2024).
import valkey

# The folder of the reference CSV files.
DATA = "data/"
# The SQL that computes the best sellers of the week 14-20 November 2026 (delivered and shipped orders, by quantity).
TOP5_SQL = """
-- One row per product: its name and the units sold.
SELECT p.name AS product, SUM(ol.quantity) AS qty
-- The order lines, read straight from the CSV file.
FROM read_csv('{d}order_lines.csv') AS ol
-- Each line's order, for the date and the status.
JOIN read_csv('{d}orders.csv')      AS o ON o.order_id = ol.order_id
-- Each line's product, for the name.
JOIN read_csv('{d}products.csv')    AS p ON p.product_id = ol.product_id
-- The week 14-20 November, delivered and shipped orders only.
WHERE o.order_date BETWEEN DATE '2026-11-14' AND DATE '2026-11-20' AND o.status IN ('delivered', 'shipped')
-- One group per product.
GROUP BY p.name
-- Most units first; the name breaks ties.
ORDER BY qty DESC, p.name
-- The five best sellers.
LIMIT 5
""".format(d=DATA)

# Step 1: the slow but exact source — SQL over the order lines.
print("Step 1 — the source of truth: SQL computes the best sellers of 14-20 November")
# Run the query in DuckDB and fetch the five rows.
top5 = duckdb.sql(TOP5_SQL).fetchall()
# Count how many order lines the query had to read to produce five rows.
lines_read = duckdb.sql("SELECT COUNT(*) FROM read_csv('{d}order_lines.csv')".format(d=DATA)).fetchall()[0][0]
# Print each best seller with its quantity.
for rank, (product, qty) in enumerate(top5, start=1):
    # One line per product: rank, name, units sold.
    print("  %d. %-28s %3d units" % (rank, product, qty))
# Remind the class what this cost: every visit would repeat this work.
print("  The query read all {:,} order lines to answer. Doing that on every visit is wasted work.".format(lines_read))

# Step 2: connect to the key-value store.
print("\nStep 2 — connect to the key-value store")
# Try a real Valkey server first; decode_responses=True returns Python strings instead of bytes.
try:
    # A client for the server on this computer, port 6379 (the default port).
    kv = valkey.Valkey(host="localhost", port=6379, decode_responses=True, socket_connect_timeout=1)
    # PING checks that the server answers; it raises an error when there is no server.
    kv.ping()
    # Report which store answers.
    print("  Connected to a Valkey server on localhost:6379")
# No server: use the in-memory stand-in that understands the same commands.
except valkey.ConnectionError:
    # fakeredis provides FakeValkey, a client with a private in-memory store.
    import fakeredis
    # Create it with the same option.
    kv = fakeredis.FakeValkey(decode_responses=True)
    # Report which store answers.
    print("  No Valkey server here: using fakeredis.FakeValkey, which answers the same commands in memory")
# Start from an empty store, so that the script gives the same output every time.
kv.flushdb()

# Step 3: a cache — keep the answer under a key, with an expiry time.
print("\nStep 3 — a cache: SET the answer with an expiry (EX 600 s), then GET it without touching SQL")
# The value is the list of best sellers written as JSON text.
value = json.dumps([{"product": p, "qty": q} for p, q in top5])
# SET key value EX 600: store it and delete it automatically after 600 seconds (10 minutes).
print("  SET home:top5 <json> EX 600 ->", kv.set("home:top5", value, ex=600))
# TTL shows the seconds the key has left to live.
print("  TTL home:top5 ->", kv.ttl("home:top5"))
# Three visitors open the home page: each one reads the key, none of them runs the SQL.
for visitor in (1, 2, 3):
    # GET returns the stored text; json.loads turns it back into a list.
    first = json.loads(kv.get("home:top5"))[0]
    # Show what the page would display first.
    print("  visitor %d: GET home:top5 -> first best seller: %s (%d units)" % (visitor, first["product"], first["qty"]))
# Summarise the saving.
print("  SQL queries run: 1. Reads from the cache: 3. After 600 s the key disappears and the next visit recomputes it.")

# Step 4: a counter — INCR adds 1 in one indivisible operation, even when many visitors arrive at once.
print("\nStep 4 — a counter: INCR visits:2026-11-21")
# Three visits; INCR creates the key at 0 if it does not exist, then adds 1 and returns the new value.
for _ in range(3):
    # Each call returns the counter after the increment.
    print("  INCR visits:2026-11-21 ->", kv.incr("visits:2026-11-21"))

# Step 5: a session store — the cart of one visitor, kept in a hash and deleted after 30 minutes of inactivity.
print("\nStep 5 — a shopping cart for one session: HSET, EXPIRE 1800, HGETALL")
# The key names the session; the value is a hash: product -> quantity.
cart = "cart:session-4821"
# HSET adds two products to the cart.
print("  HSET %s ->" % cart, kv.hset(cart, mapping={"Honey 500 g": 1, "Sourdough loaf": 2}), "fields added")
# EXPIRE sets the time to live: an abandoned cart cleans itself up after 1,800 seconds.
print("  EXPIRE %s 1800 ->" % cart, kv.expire(cart, 1800))
# HGETALL reads the whole cart in one request.
print("  HGETALL %s ->" % cart, kv.hgetall(cart))
# TTL confirms the expiry.
print("  TTL %s ->" % cart, kv.ttl(cart))

# Step 6: a leaderboard — a sorted set keeps members ordered by a score.
print("\nStep 6 — a leaderboard: ZADD the week's quantities, then a new order arrives (ZINCRBY)")
# ZADD stores each product with its quantity as the score.
kv.zadd("leaderboard:week", {p: q for p, q in top5})
# A new order of 2 olive-oil tortas arrives: ZINCRBY adds 2 to that member's score.
print("  ZINCRBY leaderboard:week 2 'Olive-oil tortas, 6 units' ->", kv.zincrby("leaderboard:week", 2, "Olive-oil tortas, 6 units"))
# ZREVRANGE 0 4 WITHSCORES returns the five highest scores, highest first.
for member, score in kv.zrevrange("leaderboard:week", 0, 4, withscores=True):
    # One line per member of the leaderboard.
    print("  %-28s %4.0f" % (member, score))

# Step 7: expiry in action — a flash offer that lives two seconds.
print("\nStep 7 — expiry: SET offer:flash ... EX 2, wait 3 seconds, GET again")
# Store the offer for 2 seconds.
kv.set("offer:flash", "10 % off honey until noon", ex=2)
# Read it at once.
print("  GET offer:flash ->", kv.get("offer:flash"))
# Wait longer than its time to live.
time.sleep(3)
# The key is gone: GET returns nothing (None in Python, (nil) in the Valkey command line).
print("  after 3 s: GET offer:flash ->", kv.get("offer:flash"), "| TTL ->", kv.ttl("offer:flash"), "(-2 means: no such key)")

# Step 8: the limit — a key-value store cannot search inside its values.
print("\nStep 8 — the limit: 'which carts contain honey?' needs every key to be opened")
# Create two more carts, so that there is something to search.
kv.hset("cart:session-4822", mapping={"Croissants 4 units": 1})
# A third cart, with honey in it.
kv.hset("cart:session-4823", mapping={"Honey 500 g": 2, "Butter 250 g": 1})
# SCAN walks through all keys that match a pattern; the store has no index on the cart contents.
opened, with_honey = 0, []
# Visit every cart key.
for key in kv.scan_iter("cart:*"):
    # One request per cart: open it.
    opened += 1
    # Keep the carts whose hash has the field 'Honey 500 g'.
    if kv.hexists(key, "Honey 500 g"):
        # Remember the key.
        with_honey.append(key)
# Report how much work the question needed.
print("  carts opened one by one: %d, carts with honey: %s" % (opened, sorted(with_honey)))
# The conclusion of the lesson.
print("  With millions of carts this is too slow: questions about the VALUES belong in SQL or a document store.")
