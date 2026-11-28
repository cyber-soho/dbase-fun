# IT 505 · Class 4 · Example 1 — sort the statements of a script into the five kinds of SQL. Educational material — Cyber.SoHo / Asen Grozdanov. Fictional data (Mercadillo 505).
# Run:  python3 sort_statements.py     (Python 3.8 or later; nothing to install)

# The script that the developer sent for the first day on the new server: one statement per text, in the order in which they would run.
DAY_ONE = [
    # Statement 1 asks the server which PostgreSQL version it runs.
    "SELECT version();",
    # Statement 2 creates the database of the market on the server.
    "CREATE DATABASE mercadillo;",
    # Statement 3 creates the table of customers, with a number that the database generates as its key.
    "CREATE TABLE customers (customer_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY, name text NOT NULL, email text NOT NULL, city text);",
    # Statement 4 stores the first customer.
    "INSERT INTO customers (name, email, city) VALUES ('Lucía Fernández', 'lucia.fernandez@example.es', 'Madrid');",
    # Statement 5 reads the customers back.
    "SELECT name, city FROM customers;",
    # Statement 6 allows the role analyst to read the table.
    "GRANT SELECT ON customers TO analyst;",
    # Statement 7 opens a transaction: the next changes are kept together until COMMIT or ROLLBACK.
    "BEGIN;",
    # Statement 8 corrects the city of one customer.
    "UPDATE customers SET city = 'Getafe' WHERE email = 'lucia.fernandez@example.es';",
    # Statement 9 removes the customers whose city is unknown.
    "DELETE FROM customers WHERE city IS NULL;",
    # Statement 10 makes the two changes of the transaction permanent.
    "COMMIT;",
    # Statement 11 adds a column for a telephone number.
    "ALTER TABLE customers ADD COLUMN phone text;",
    # Statement 12 takes the reading permission away from the analyst.
    "REVOKE SELECT ON customers FROM analyst;",
# The square bracket closes the list of twelve statements.
]

# The first word of a statement tells its kind; this dictionary maps each first word to one of the five kinds.
KIND_OF = {
    # CREATE, ALTER and DROP define structures: Data Definition Language.
    "CREATE": "DDL", "ALTER": "DDL", "DROP": "DDL",
    # INSERT, UPDATE and DELETE change rows: Data Manipulation Language.
    "INSERT": "DML", "UPDATE": "DML", "DELETE": "DML",
    # SELECT only reads: Data Query Language.
    "SELECT": "DQL",
    # GRANT and REVOKE give and take permissions: Data Control Language.
    "GRANT": "DCL", "REVOKE": "DCL",
    # BEGIN, COMMIT and ROLLBACK group and finish changes: Transaction Control Language.
    "BEGIN": "TCL", "COMMIT": "TCL", "ROLLBACK": "TCL",
# The brace closes the dictionary.
}

# For each kind, a short answer to the question of the review: what does a statement of this kind change?
CHANGES = {
    # Definition statements change the structure.
    "DDL": "the structure: databases, tables, columns",
    # Manipulation statements change the stored rows.
    "DML": "the rows stored in the tables",
    # Query statements change nothing.
    "DQL": "nothing: it only reads",
    # Control statements change permissions.
    "DCL": "who is allowed to do what",
    # Transaction statements decide when changes become permanent.
    "TCL": "when the changes become permanent",
# The brace closes the second dictionary.
}

# A counter for every kind, starting at zero; the keys are taken from CHANGES so that the five kinds are always listed in the same order.
counts = {kind: 0 for kind in CHANGES}
# An empty list that will collect the numbers of the statements that only read.
read_only = []
# The heading of the review table; the spaces line up the columns.
print(" #  kind  statement (first four words)               changes")
# Go through the statements one by one; enumerate numbers them from 1.
for number, statement in enumerate(DAY_ONE, start=1):
    # Remove the final semicolon and cut the statement into words at every space.
    words = statement.rstrip(";").split()
    # Look up the kind of the first word, written in capital letters.
    kind = KIND_OF[words[0].upper()]
    # Count one more statement of this kind.
    counts[kind] += 1
    # A query statement only reads ...
    if kind == "DQL":
        # ... so its number goes into the list of read-only statements.
        read_only.append(number)
    # The first four words are enough to recognise a statement in the review.
    preview = " ".join(words[:4])
    # Print one line of the review: number, kind, the first words, and what the statement changes.
    print(f"{number:>2}  {kind}   {preview:<43} {CHANGES[kind]}")
# An empty line separates the table from the summary.
print()
# The title of the summary.
print("Statements of each kind:")
# Go through the five kinds in their fixed order.
for kind, total in counts.items():
    # One line per kind: a small bar of squares and the number.
    print(f"  {kind}  {'■' * total} {total}")
# Another empty line.
print()
# The statements that a read-only user may run without changing anything.
print("Only read (safe for a read-only user):", read_only)
# All the other statements change something on the server: these are the ones to check before running the script.
print("Change something on the server:", len(DAY_ONE) - len(read_only), "of", len(DAY_ONE))
