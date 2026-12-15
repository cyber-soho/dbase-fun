-- IT 505 · Class 12 · Example 2 — One order, one document: Mercadillo 505's order history as JSON documents in PostgreSQL (JSONB).
-- Task: give the mobile app's 'My orders' screen one self-contained JSON document per order (customer and lines inside it),
-- store the 718 documents in a jsonb column, read fields with -> and ->>, query by example with @>, add a field that only
-- one document has, and see the cost of embedding: the same customer copied into every one of her orders.
-- Database: the Mercadillo 505 reference database (fictional data), PostgreSQL 16 or later (jsonb has existed since 9.4).
-- Run: in DBeaver open this file on the database and press Alt+X (Execute script), or: psql -d mercadillo -f l2_order_documents.sql
-- Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

-- Step 1 — the relational answer: order M505-1041 is spread over four tables, so reading it needs joins.
-- SELECT lists the columns the order screen needs: order, date, customer, city, product, quantity, price.
SELECT o.order_id, o.order_date, c.name AS customer, c.city, p.name AS product, ol.quantity, ol.unit_price
-- The order itself.
FROM orders AS o
-- Its customer, through the foreign key customer_id.
INNER JOIN customers   AS c  ON c.customer_id = o.customer_id
-- Its lines, through order_id.
INNER JOIN order_lines AS ol ON ol.order_id   = o.order_id
-- The product of each line, through product_id.
INNER JOIN products    AS p  ON p.product_id  = ol.product_id
-- Only Marta Iglesias's Saturday order.
WHERE o.order_id = 'M505-1041'
-- One row per line, alphabetically by product.
ORDER BY p.name;

-- Step 2 — the same order as ONE JSON document: objects in braces, the list of lines in brackets.
-- jsonb_pretty prints the document on several indented lines so that people can read it.
SELECT jsonb_pretty(
  -- jsonb_build_object takes pairs of key and value and returns one JSON object.
  jsonb_build_object(
    -- The order's own fields.
    'order_id', o.order_id, 'date', o.order_date, 'status', o.status, 'payment', o.payment_method,
    -- The customer is EMBEDDED: a small object inside the order, not a number that points elsewhere.
    'customer', jsonb_build_object('name', c.name, 'city', c.city),
    -- The lines are an array of objects; jsonb_agg gathers one object per line into that array.
    'lines', (SELECT jsonb_agg(jsonb_build_object('product', p.name, 'qty', ol.quantity, 'price', ol.unit_price) ORDER BY p.name)
              -- The lines of this order, with the product name.
              FROM order_lines AS ol INNER JOIN products AS p ON p.product_id = ol.product_id
              -- The correlated condition: only the lines of the order of the outer query.
              WHERE ol.order_id = o.order_id)
  -- End of the object.
  )) AS document
-- The order and its customer.
FROM orders AS o INNER JOIN customers AS c ON c.customer_id = o.customer_id
-- The same order as in Step 1.
WHERE o.order_id = 'M505-1041';

-- Step 3 — a table of documents: one row per order, the whole order in one jsonb column.
-- Start clean, so that the script can be run again.
DROP TABLE IF EXISTS order_docs;
-- The key stays an ordinary column; everything else lives in the document.
CREATE TABLE order_docs (
  -- The order number identifies the document, like _id in a document database.
  order_id TEXT PRIMARY KEY,
  -- jsonb stores the document in a parsed, binary form that PostgreSQL can search and index.
  doc      JSONB NOT NULL
-- End of the table definition.
);
-- Fill it with one document per order: the same expression as in Step 2, for all 718 orders.
INSERT INTO order_docs (order_id, doc)
-- The key, then the document.
SELECT o.order_id,
  -- The document of the order.
  jsonb_build_object(
    -- The order's fields.
    'order_id', o.order_id, 'date', o.order_date, 'status', o.status, 'payment', o.payment_method,
    -- The embedded customer.
    'customer', jsonb_build_object('name', c.name, 'city', c.city),
    -- The lines; COALESCE gives an empty array to the one order whose only line was set aside in Lab 1 (M505-1045).
    'lines', COALESCE((SELECT jsonb_agg(jsonb_build_object('product', p.name, 'qty', ol.quantity, 'price', ol.unit_price) ORDER BY p.name)
                       -- The lines of the order with their product names.
                       FROM order_lines AS ol INNER JOIN products AS p ON p.product_id = ol.product_id
                       -- Only this order's lines.
                       WHERE ol.order_id = o.order_id), '[]'::jsonb))
-- Every order with its customer.
FROM orders AS o INNER JOIN customers AS c ON c.customer_id = o.customer_id;

-- Step 4 — read fields: -> returns JSON (keeps quotes and structure), ->> returns plain text.
-- The customer object, the customer name as JSON, the same name as text, and the number of lines.
SELECT doc -> 'customer'                   AS customer_json,
       -- -> then -> walks two levels down and still returns JSON: note the double quotes in the result.
       doc -> 'customer' -> 'name'         AS name_as_json,
       -- ->> returns the last step as text, ready to compare with a text value.
       doc -> 'customer' ->> 'name'        AS name_as_text,
       -- jsonb_array_length counts the elements of the lines array.
       jsonb_array_length(doc -> 'lines')  AS number_of_lines
-- From the table of documents.
FROM order_docs
-- Marta's order again.
WHERE order_id = 'M505-1041';

-- Step 5 — query by example: @> asks 'does the document CONTAIN this smaller document?'
-- How many orders came from customers in Getafe? The example document is {"customer": {"city": "Getafe"}}.
SELECT COUNT(*) AS getafe_orders
-- Search the documents.
FROM order_docs
-- Containment: the order's customer object contains the pair city = Getafe.
WHERE doc @> '{"customer": {"city": "Getafe"}}';
-- How many orders contain at least one line of saffron? An array in the example matches any element of the document's array.
SELECT COUNT(*) AS saffron_orders
-- Search the documents.
FROM order_docs
-- Containment inside an array: one element of lines must contain the pair product = Saffron 1 g.
WHERE doc @> '{"lines": [{"product": "Saffron 1 g"}]}';
-- The relational way gives the same number: join the lines to the products and count distinct orders.
SELECT COUNT(DISTINCT ol.order_id) AS saffron_orders_relational
-- Lines and products.
FROM order_lines AS ol INNER JOIN products AS p ON p.product_id = ol.product_id
-- The same product.
WHERE p.name = 'Saffron 1 g';

-- Step 6 — flexible structure: ONE document gets a field that no other document has, without ALTER TABLE.
-- || merges two JSON objects; the new key gift_message is added to Nuria Campos's order only.
UPDATE order_docs SET doc = doc || '{"gift_message": "Happy birthday, Lola!"}'
-- Only this order changes.
WHERE order_id = 'M505-1047';
-- The ? operator asks 'does the document have this key?'; read the message as text.
SELECT order_id, doc ->> 'gift_message' AS gift_message
-- Search the documents.
FROM order_docs
-- Only documents that have the key.
WHERE doc ? 'gift_message';

-- Step 7 — the price of embedding: the customer is copied into every one of her orders.
-- How many documents hold a copy of Marta Iglesias's name and city? If she moves to Getafe, all of them must change.
SELECT COUNT(*) AS documents_with_a_copy_of_marta
-- Search the documents.
FROM order_docs
-- Containment on the embedded customer object.
WHERE doc @> '{"customer": {"name": "Marta Iglesias"}}';
-- In the relational design her city is stored once: one row to update.
SELECT COUNT(*) AS rows_to_update_in_customers
-- The customers table.
FROM customers
-- Marta's row.
WHERE name = 'Marta Iglesias';

-- Step 8 — a GIN index makes containment fast when there are millions of documents; and how big is one document?
-- A GIN (Generalized Inverted Index) records which documents contain each key and value; jsonb_path_ops is the compact variant for @>.
CREATE INDEX order_docs_doc_gin ON order_docs USING GIN (doc jsonb_path_ops);
-- pg_column_size gives the bytes one stored document takes; the average and the largest over all 718.
SELECT COUNT(*) AS documents, ROUND(AVG(pg_column_size(doc))) AS avg_bytes, MAX(pg_column_size(doc)) AS max_bytes,
       -- The largest order in lines, for comparison.
       MAX(jsonb_array_length(doc -> 'lines')) AS max_lines
-- All documents.
FROM order_docs;
-- FerretDB / MongoDB shell, for comparison only (not run here): db.orders.find({"customer.city": "Getafe"}).count()
-- and db.orders.find({"lines.product": "Saffron 1 g"}) — the same 'query by example' written as a filter document.
