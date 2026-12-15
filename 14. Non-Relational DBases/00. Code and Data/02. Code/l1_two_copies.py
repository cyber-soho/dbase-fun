# IT 505 · Class 12 · Example 1 — Two copies of the stock: what happens when the link between them breaks (CAP and BASE).
# Task: Mercadillo 505 keeps two copies (replicas) of its shop database, one in Madrid and one in the Getafe warehouse.
# The script replays the same five minutes twice — once with the CP choice (consistency first) and once with the AP choice
# (availability first) — for two kinds of data: the stock of Saffron 1 g and the 'favourites' counter of its product page.
# Run: python l1_two_copies.py   (Python 3.10 or later; no database and no library to install; the data is fictional)
# Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

# copy.deepcopy gives each of the two runs its own fresh pair of copies, so the CP run cannot change the AP run.
import copy

# The state of one copy when the day starts: 3 jars of saffron in stock and 120 'favourite' clicks on the product page.
START = {"stock": 3, "favourites": 120}
# The two copies of the database, one per site; at the start they hold exactly the same values.
SITES = ["Madrid", "Getafe"]
# The events of the morning, in time order: (clock time, site that receives the request, kind of request, amount, who asks).
EVENTS = [
    # A normal order while the network works: both copies must show the new stock.
    ("10:00:00", "Madrid", "order", 1, "Ana (web shop)"),
    # The network link between Madrid and Getafe breaks: this is the partition of the CAP theorem.
    ("10:00:05", None, "link_down", 0, "network"),
    # Lucía, served by the Madrid copy, orders 2 jars during the partition.
    ("10:00:07", "Madrid", "order", 2, "Lucía (web shop)"),
    # Diego, served by the Getafe copy, orders 1 jar during the same partition.
    ("10:00:09", "Getafe", "order", 1, "Diego (phone order)"),
    # Five shoppers click 'favourite' on the product page served from Madrid.
    ("10:00:20", "Madrid", "favourite", 5, "5 shoppers"),
    # Three shoppers click 'favourite' on the page served from Getafe.
    ("10:00:30", "Getafe", "favourite", 3, "3 shoppers"),
    # The link works again: the copies can talk to each other.
    ("10:01:00", None, "link_up", 0, "network"),
]


# Print one line that shows both copies side by side, so the class can compare them at every moment.
def show(copies, label):
    # Build the text of each copy: its stock and its favourites counter.
    parts = ["%s: stock %d, favourites %d" % (s, copies[s]["stock"], copies[s]["favourites"]) for s in SITES]
    # The copies agree when every value is the same on both sides.
    same = copies["Madrid"] == copies["Getafe"]
    # One line: the label, the two copies, and whether they agree.
    print("  %-34s %s   |   %s   -> %s" % (label, parts[0], parts[1], "the copies agree" if same else "THE COPIES DISAGREE"))


# Run the morning once with one policy: 'CP' (refuse what cannot be confirmed by both copies) or 'AP' (always answer).
def run(policy):
    # Each run starts from two identical copies.
    copies = {s: copy.deepcopy(START) for s in SITES}
    # The link is up at the start of the morning.
    link_up = True
    # Each copy remembers the writes it accepted alone, so that it can send them to the other copy later (its 'log').
    pending = {s: [] for s in SITES}
    # Count the requests the system refused and the customers it told 'confirmed'.
    refused, confirmed = 0, []
    # Go through the events in time order.
    for t, site, kind, amount, who in EVENTS:
        # The network breaks: from now on the copies cannot exchange anything.
        if kind == "link_down":
            # Remember that the link is down.
            link_up = False
            # Say it in the output.
            print("  %s  the link Madrid <-> Getafe is DOWN (network partition)" % t)
            # Nothing else happens at this event.
            continue
        # The network works again: the copies exchange what they accepted alone (reconciliation, done in Step 6).
        if kind == "link_up":
            # Remember that the link is up.
            link_up = True
            # Say it in the output.
            print("  %s  the link is UP again" % t)
            # The reconciliation is shown separately, so stop here.
            break
        # While the link is up, every write goes to both copies at once (synchronous replication).
        if link_up:
            # Apply the write to both copies.
            for s in SITES:
                # An order lowers the stock; a 'favourite' click raises the counter.
                copies[s]["stock" if kind == "order" else "favourites"] += -amount if kind == "order" else amount
            # The customer gets an answer, and it is correct on both sides.
            print("  %s  %-20s %-9s x%d at %-6s -> accepted on BOTH copies" % (t, who, kind, amount, site))
            # Keep the customer in the list of confirmed orders.
            if kind == "order":
                confirmed.append(who)
            # Go to the next event.
            continue
        # During the partition with the CP policy: the copy cannot confirm the write with its partner, so it refuses it.
        if policy == "CP":
            # Count the refusal.
            refused += 1
            # The customer sees an error page instead of a possibly wrong answer.
            print("  %s  %-20s %-9s x%d at %-6s -> REFUSED: 'please try again in a minute'" % (t, who, kind, amount, site))
            # Nothing changes in the copies.
            continue
        # During the partition with the AP policy: the local copy accepts the write alone and remembers it.
        copies[site]["stock" if kind == "order" else "favourites"] += -amount if kind == "order" else amount
        # The write is kept in the copy's log, to be sent when the link returns.
        pending[site].append((t, kind, amount, who))
        # The customer gets 'accepted', although the other copy does not know it yet.
        print("  %s  %-20s %-9s x%d at %-6s -> accepted on %s ONLY" % (t, who, kind, amount, site, site.upper()))
        # An accepted order is a promise to the customer.
        if kind == "order":
            confirmed.append(who)
    # Return everything the next steps need.
    return copies, pending, refused, confirmed


# Step 1: the two copies at the start of the morning.
print("Step 1 — the starting state: two copies that agree")
# Show the identical copies.
show({s: copy.deepcopy(START) for s in SITES}, "10:00:00 before any request")

# Step 2: while the network works, an order changes both copies; this is replication.
print("\nStep 2 — a normal minute: one order, both copies change (replication)")
# The first event of the list, alone, with both copies.
c = {s: copy.deepcopy(START) for s in SITES}
# Ana's order lowers the stock on both copies.
for s in SITES:
    # One jar fewer on each side.
    c[s]["stock"] -= 1
# Show that the copies still agree.
show(c, "10:00:00 after Ana's order")

# Step 3: the partition starts; the question of the CAP theorem is now real.
print("\nStep 3 — 10:00:05 the link breaks: a network partition")
# Explain the choice the system must make for every request that arrives now.
print("  Every request from now on reaches only ONE copy. The system must choose:")
# The first possible answer.
print("  C (consistency): refuse what cannot be confirmed by both copies, or")
# The second possible answer.
print("  A (availability): answer every request with the copy it reaches, and repair later.")

# Step 4: the CP choice.
print("\nStep 4 — CP choice (consistency first): the copies refuse writes during the partition")
# Replay the morning with the CP policy.
cp, _, cp_refused, cp_ok = run("CP")
# Show the copies at the end of the partition.
show(cp, "10:01:00 end of the partition")
# Summarise the price of the CP choice.
print("  Result: %d requests refused, %d order confirmed (%s); no jar sold twice." % (cp_refused, len(cp_ok), ", ".join(cp_ok)))

# Step 5: the AP choice.
print("\nStep 5 — AP choice (availability first): both copies accept, and they now disagree")
# Replay the morning with the AP policy.
ap, pending, ap_refused, ap_ok = run("AP")
# Show the two different copies.
show(ap, "10:01:00 end of the partition")
# During the partition two customers saw different favourite counts and both orders were confirmed.
print("  Result: %d requests refused, %d orders confirmed (%s)." % (ap_refused, len(ap_ok), ", ".join(ap_ok)))

# Step 6: the link is back, so the copies exchange their logs and converge.
print("\nStep 6 — 10:01:00 the link is back: reconciliation (eventual consistency)")
# Start from what each copy saw before the partition: stock 2, favourites 120.
merged = {"stock": START["stock"] - 1, "favourites": START["favourites"]}
# Apply every write that either copy accepted alone, in time order.
for t, kind, amount, who in sorted(pending["Madrid"] + pending["Getafe"]):
    # Orders lower the stock, clicks raise the counter: the same arithmetic on both copies gives the same result.
    merged["stock" if kind == "order" else "favourites"] += -amount if kind == "order" else amount
    # Print each replayed write.
    print("  replay %s %-20s %-9s x%d" % (t, who, kind, amount))
# Both copies now hold the merged values: they agree again.
show({s: dict(merged) for s in SITES}, "after the exchange")
# The counter merged without harm; the stock went below zero.
print("  favourites: %d on both copies — the counter converged; no click was lost." % merged["favourites"])
# Explain the conflict that the AP choice created.
print("  stock: %d — one jar was promised twice. The last confirmed order (Diego, 10:00:09) cannot be served:"
      % merged["stock"])
# The business, not the database, must repair it.
print("  the shop must contact him, apologise and refund. That is the price of availability for stock.")

# Step 7: the decision the shop writes down, data by data.
print("\nStep 7 — the decision table: which data gets which choice")
# The rows of the table: data, the choice during a partition, the model, and the family of database that fits.
TABLE = [
    ("payment and stock", "CP — refuse rather than be wrong", "ACID", "relational (PostgreSQL)"),
    ("favourites counter", "AP — answer now, merge later", "BASE", "key-value (Valkey) or wide-column"),
    ("shopping cart", "AP — never lose an 'add to cart'", "BASE", "key-value or document"),
    ("product page text", "AP — an old version for 1 s is fine", "BASE", "document (JSON)"),
]
# Print the header of the table.
print("  %-20s %-38s %-6s %s" % ("data", "choice during a partition", "model", "family that fits"))
# Print each row with fixed column widths.
for row in TABLE:
    # One row of the decision table.
    print("  %-20s %-38s %-6s %s" % row)
