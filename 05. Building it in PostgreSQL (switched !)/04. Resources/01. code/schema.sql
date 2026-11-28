-- IT 505 · Class 4 · Example 2 — schema.sql: the four tables of Mercadillo 505, with their types and keys. Educational material — Cyber.SoHo / Asen Grozdanov. Fictional data (Mercadillo 505).
-- Run it in DBeaver on the database mercadillo (Execute script, Alt+X), or: psql -d mercadillo -f schema.sql . PostgreSQL 16 or later.

-- Remove the child table order_lines first; IF EXISTS turns the error “table does not exist” into a short notice.
DROP TABLE IF EXISTS order_lines;
-- Then orders, the child of customers.
DROP TABLE IF EXISTS orders;
-- Then products, which no table refers to any more.
DROP TABLE IF EXISTS products;
-- And last the parent customers: children are dropped before their parents.
DROP TABLE IF EXISTS customers;

-- Try to create orders while customers does not exist yet; this statement is here to show the error.
CREATE TABLE orders (
-- The order number is the primary key of orders.
  order_id    text PRIMARY KEY,
-- The foreign key names the table customers, which is not there: the whole statement is refused.
  customer_id integer REFERENCES customers (customer_id)
-- End of the statement; nothing is created.
);

-- Create the parent table customers: one row per customer.
CREATE TABLE customers (
-- A whole number that the database generates itself (1, 2, 3 …) and that identifies the customer: the primary key.
  customer_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
-- The name is text and is required: NOT NULL refuses a missing value.
  name        text NOT NULL,
-- The e-mail address is text and required; Lesson 3 adds the rule that it must be unique.
  email       text NOT NULL,
-- The city may stay empty when it is not known.
  city        text
-- End of the definition of customers.
);

-- Create the second parent table: one row per product.
CREATE TABLE products (
-- The generated number of the product, its primary key.
  product_id  integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
-- The name of the product is required.
  name        text NOT NULL,
-- The price of one unit: numeric(8,2) keeps exactly 8 digits, 2 of them after the decimal point, so 7.40 stays 7.40.
  unit_price  numeric(8,2) NOT NULL
-- End of the definition of products.
);

-- Create orders now that its parent table exists.
CREATE TABLE orders (
-- The order number that the market already prints, such as M505-1041, is the primary key: a natural key.
  order_id    text PRIMARY KEY,
-- The day of the order, stored with the type date (year-month-day), not as text.
  order_date  date NOT NULL,
-- The foreign key: REFERENCES accepts only numbers that exist in customers.customer_id.
  customer_id integer NOT NULL REFERENCES customers (customer_id)
-- End of the definition of orders.
);

-- Create the linking table: one row per product inside one order.
CREATE TABLE order_lines (
-- First foreign key: the order to which the line belongs.
  order_id    text    NOT NULL REFERENCES orders (order_id),
-- Second foreign key: the product sold on this line.
  product_id  integer NOT NULL REFERENCES products (product_id),
-- The number of units, a whole number.
  quantity    integer NOT NULL,
-- The primary key is the pair (order_id, product_id), a composite key, written after the columns.
  PRIMARY KEY (order_id, product_id)
-- End of the definition of order_lines.
);

-- Add three customers; the column customer_id is not named, because the database fills it.
INSERT INTO customers (name, email, city) VALUES
-- The first customer.
  ('Lucía Fernández', 'lucia.fernandez@example.es', 'Madrid'),
-- The second customer.
  ('Javier Ortega',   'javier.ortega@example.es',   'Madrid'),
-- The third customer.
  ('Marta Ruiz',      'marta.ruiz@example.es',      'Alcalá de Henares')
-- RETURNING shows the rows as they were stored, with the numbers the database chose.
RETURNING customer_id, name;

-- GENERATED ALWAYS means the database always chooses the number, so a value written by hand is refused.
INSERT INTO customers (customer_id, name, email, city)
-- The value 10 for customer_id is the cause of the error.
VALUES (10, 'Pablo Martín', 'pablo.martin@example.es', 'Madrid');

-- Add 0.1 and 0.2 as double precision, a binary type for approximate numbers; :: converts a value to the type written after it.
SELECT 0.1::double precision + 0.2::double precision AS approximate_sum,
-- Add the same two values as numeric(8,2), the exact decimal type used for money.
       0.1::numeric(8,2) + 0.2::numeric(8,2)          AS exact_sum;

-- information_schema.columns is a view in which the database describes every column it holds.
SELECT table_name, column_name, data_type, is_nullable
-- Read that description ...
FROM information_schema.columns
-- ... for the tables of the schema public, where our four tables live ...
WHERE table_schema = 'public'
-- ... table by table, in the order in which the columns were defined.
ORDER BY table_name, ordinal_position;
