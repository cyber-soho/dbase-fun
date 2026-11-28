-- IT 505 · Class 4 · Example 4 — load_and_protect.sql: bulk load, INSERT … SELECT, UPDATE and DELETE, transactions. Educational material — Cyber.SoHo / Asen Grozdanov. Fictional data (Mercadillo 505).
-- Run it after rules_and_index.sql, with psql (for the \copy line). In DBeaver, import the CSV file with Import Data instead of the \copy line.

-- TRUNCATE removes every row of the four tables at once; RESTART IDENTITY starts the generated numbers again at 1.
TRUNCATE order_lines, orders, products, customers RESTART IDENTITY;

-- A staging table receives the file exactly as it is; every column is text, so no line can be refused for its type.
CREATE TABLE staging_orders (
-- The first five columns of the export file.
  order_id text, order_date text, customer_name text, customer_email text, city text,
-- The next four columns.
  referred_by text, product text, category text, producer text,
-- The last four columns.
  unit_price text, quantity text, payment_method text, status text
-- End of the definition of the staging table.
);

-- psql only: \copy reads the file on YOUR computer and sends it to the server; in DBeaver use instead: right-click staging_orders → Import Data → CSV.
\copy staging_orders FROM 'C:/IT505/m505_weekend.csv' WITH (FORMAT csv, HEADER true)

-- Count the lines of the file, and the different customers and orders that they describe.
SELECT count(*) AS file_lines,
-- count(DISTINCT …) counts every e-mail address once.
       count(DISTINCT customer_email) AS customers,
-- The same for the order numbers.
       count(DISTINCT order_id) AS orders
-- All three numbers come from the staging table.
FROM staging_orders;

-- INSERT … SELECT stores the result of a query: here every different (name, e-mail, city).
INSERT INTO customers (name, email, city)
-- DISTINCT should give one row per customer ...
SELECT DISTINCT customer_name, customer_email, city
-- ... but Javier's city is written in two ways in the file.
FROM staging_orders;

-- A statement that fails changes nothing: count the customers.
SELECT count(*) AS customers_stored FROM customers;

-- Change the city to 'Madrid' ...
UPDATE staging_orders SET city = 'Madrid'
-- ... only in the rows where it is Madrid written in another way; WHERE decides which rows change.
WHERE lower(city) = 'madrid' AND city <> 'Madrid';

-- The same INSERT … SELECT as before.
INSERT INTO customers (name, email, city)
-- Now each customer appears once.
SELECT DISTINCT customer_name, customer_email, city
-- From the repaired staging table ...
FROM staging_orders
-- ... in alphabetical order, so that the generated numbers are the same on every computer.
ORDER BY customer_name;

-- The failed first try used up generated numbers, and they are not given back: a key must be unique, not consecutive.
SELECT customer_id, name FROM customers ORDER BY customer_id;

-- Every different product with its price; the text '7.40' is converted to numeric(8,2).
INSERT INTO products (name, unit_price)
-- DISTINCT keeps every product once; your own design also keeps category and producer, in their own tables.
SELECT DISTINCT product, unit_price::numeric(8,2)
-- From the staging table ...
FROM staging_orders
-- ... in alphabetical order.
ORDER BY product;

-- Every different order with its date, its customer and its status.
INSERT INTO orders (order_id, order_date, customer_id, status)
-- The date text is converted to the type date; c.customer_id comes from the table customers.
SELECT DISTINCT s.order_id, s.order_date::date, c.customer_id, s.status
-- s is a short name for the staging table.
FROM staging_orders s
-- JOIN … ON finds the customer row whose e-mail is the e-mail of the line: a lookup (joins are the subject of Class 5).
JOIN customers c ON c.email = s.customer_email;

-- Every different (order, product) pair with its quantity.
INSERT INTO order_lines (order_id, product_id, quantity)
-- The quantity text is converted to integer; p.product_id comes from products.
SELECT DISTINCT s.order_id, p.product_id, s.quantity::integer
-- The staging table again.
FROM staging_orders s
-- The lookup of the product number by its name; DISTINCT drops the line that the file repeats.
JOIN products p ON p.name = s.product;

-- Lines in the file ...
SELECT (SELECT count(*) FROM staging_orders) AS file_lines,
-- ... different lines in the file ...
       (SELECT count(*) FROM (SELECT DISTINCT * FROM staging_orders) AS d) AS distinct_lines,
-- ... and order lines stored: the last two numbers must be equal.
       (SELECT count(*) FROM order_lines) AS loaded_lines;

-- Set the stock of one product; WHERE selects exactly one row.
UPDATE products SET stock = 2 WHERE name = 'Saffron 1 g';

-- From here on, nothing is permanent until COMMIT.
BEGIN;

-- A DELETE without WHERE removes every row of the table: the classic mistake.
DELETE FROM order_lines;

-- Inside the transaction the table is empty.
SELECT count(*) AS order_lines_now FROM order_lines;

-- ROLLBACK cancels every change made since BEGIN.
ROLLBACK;

-- The eleven lines are there again.
SELECT count(*) AS order_lines_now FROM order_lines;

-- A sale is three changes that belong together: the order, its line, and the stock.
BEGIN;

-- The order of Marta Ruiz; date and status take their defaults.
INSERT INTO orders (order_id, customer_id)
-- The subquery between brackets finds Marta's customer number from her e-mail address.
VALUES ('M505-1050', (SELECT customer_id FROM customers WHERE email = 'marta.ruiz@example.es'));

-- Three units of product 4, which is Saffron 1 g (see the step that filled products).
INSERT INTO order_lines (order_id, product_id, quantity) VALUES ('M505-1050', 4, 3);

-- 2 − 3 = −1, and the CHECK constraint on stock refuses a negative number.
UPDATE products SET stock = stock - 3 WHERE product_id = 4;

-- After an error, PostgreSQL refuses every statement of the transaction until ROLLBACK.
SELECT order_id FROM orders WHERE order_id = 'M505-1050';

-- End the failed transaction.
ROLLBACK;

-- Steps 1 and 2 had succeeded, yet they were undone together with step 3.
SELECT count(*) AS orders_1050 FROM orders WHERE order_id = 'M505-1050';

-- Start again, this time with a quantity that the stock allows.
BEGIN;

-- The same order as before ...
INSERT INTO orders (order_id, customer_id)
-- ... for the same customer, found by her e-mail address.
VALUES ('M505-1050', (SELECT customer_id FROM customers WHERE email = 'marta.ruiz@example.es'));

-- Two units of saffron.
INSERT INTO order_lines (order_id, product_id, quantity) VALUES ('M505-1050', 4, 2);

-- 2 − 2 = 0, which the CHECK constraint allows.
UPDATE products SET stock = stock - 2 WHERE product_id = 4;

-- COMMIT makes the three changes permanent together; after COMMIT, ROLLBACK can no longer undo them.
COMMIT;

-- The product sold, its stock now, and the number of lines of the new order.
SELECT name, stock,
-- A subquery counts the lines of order M505-1050.
       (SELECT count(*) FROM order_lines WHERE order_id = 'M505-1050') AS lines_of_1050
-- From products ...
FROM products
-- ... the row of product 4 only.
WHERE product_id = 4;
