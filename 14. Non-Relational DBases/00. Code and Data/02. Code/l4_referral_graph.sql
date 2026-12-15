-- IT 505 · Class 12 · Example 4 — Who brought whom: the referral network of Mercadillo 505 as a graph, walked with a recursive query.
-- Task: marketing wants to reward the customer who brought the most new customers 'directly and indirectly' (the people they
-- referred, the people those referred, and so on), to see the longest chain of referrals, and to know which two products are
-- bought together most often. Customers are the nodes; 'referred_by' and 'in the same order' are the relationships.
-- Database: the Mercadillo 505 reference database (fictional data), PostgreSQL 16 or later; DuckDB runs it unchanged.
-- Run: in DBeaver open this file on the database and press Alt+X (Execute script), or: psql -d mercadillo -f l4_referral_graph.sql
-- Legal: Cyber.SoHo Legal Notice, Terms of Use and Acceptable Use Policy (v2.0) — https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html

-- Step 1 — the graph inside the tables: every customer is a node, every non-empty referred_by is an edge.
-- COUNT(*) counts the nodes; COUNT(referred_by) counts only the rows that have a referrer, the edges.
SELECT COUNT(*) AS nodes_customers, COUNT(referred_by) AS edges_referrals,
       -- Customers whom nobody referred are the starting points (roots) of the network.
       COUNT(*) - COUNT(referred_by) AS roots_not_referred
-- One table holds the whole graph.
FROM customers;

-- Step 2 — one hop: the self-join of Class 9 counts only the people a customer referred directly.
-- The referrer's name and the number of customers who name this referrer.
SELECT r.name AS referrer, COUNT(*) AS brought_directly
-- c is the referred customer.
FROM customers AS c
-- r is the referrer: one step along the edge.
INNER JOIN customers AS r ON c.referred_by = r.customer_id
-- One result row per referrer.
GROUP BY r.name
-- Most first; the name breaks ties.
ORDER BY brought_directly DESC, r.name
-- The top three.
LIMIT 3;

-- Step 3 — walk the graph: everyone Víctor Cano brought, directly and indirectly, level by level.
-- WITH RECURSIVE names a result that is built in rounds; walk has the customer, the level (depth) and the path so far.
WITH RECURSIVE walk (customer_id, name, depth, path) AS (
  -- The anchor member: round 0 is the starting node alone.
  SELECT customer_id, name, 0, CAST(name AS TEXT)
  -- From the customers table.
  FROM customers
  -- The node where the walk starts.
  WHERE name = 'Víctor Cano'
  -- UNION ALL adds the rows of each new round to the rows already found.
  UNION ALL
  -- The recursive member: the customers whose referrer was found in the previous round, one level deeper.
  SELECT c.customer_id, c.name, w.depth + 1, w.path || ' → ' || c.name
  -- Follow every edge that starts at a node of the previous round.
  FROM customers AS c INNER JOIN walk AS w ON c.referred_by = w.customer_id
  -- A safety limit: in a graph with a loop the walk would otherwise never end.
  WHERE w.depth < 10
-- End of the recursive definition.
)
-- Show every node reached, with its level and the path from Víctor Cano.
SELECT depth, name, path
-- From the result of the walk.
FROM walk
-- Level by level, then alphabetically.
ORDER BY depth, name;

-- Step 4 — the whole network of every customer: the same walk started from all 154 nodes at once.
-- root is the customer where the walk started; it is carried unchanged through every round.
WITH RECURSIVE down (root, customer_id, depth) AS (
  -- Round 0: every customer is the root of its own walk.
  SELECT customer_id, customer_id, 0
  -- All customers.
  FROM customers
  -- Add the next rounds.
  UNION ALL
  -- One level deeper for every walk.
  SELECT d.root, c.customer_id, d.depth + 1
  -- Follow the edges.
  FROM customers AS c INNER JOIN down AS d ON c.referred_by = d.customer_id
  -- The same safety limit.
  WHERE d.depth < 10
-- End of the recursive definition.
)
-- For each root: the people brought directly (level 1), the whole network (levels 1 and deeper), and the number of levels.
SELECT r.name AS customer, COUNT(*) FILTER (WHERE d.depth = 1) AS directly,
       -- Everybody below the root, at any level.
       COUNT(*) FILTER (WHERE d.depth >= 1) AS whole_network, MAX(d.depth) AS levels
-- The walks, with the root's name.
FROM down AS d INNER JOIN customers AS r ON r.customer_id = d.root
-- One row per root.
GROUP BY r.name
-- The largest networks first.
ORDER BY whole_network DESC, directly DESC, r.name
-- The top five.
LIMIT 5;

-- Step 5 — the longest chain in the whole graph: walk down from every root and keep the deepest paths.
-- The same walk as in Step 3, but starting from all customers whom nobody referred.
WITH RECURSIVE chain (customer_id, depth, path) AS (
  -- The roots of the network.
  SELECT customer_id, 0, CAST(name AS TEXT)
  -- From customers.
  FROM customers
  -- Nobody referred them.
  WHERE referred_by IS NULL
  -- Add the next rounds.
  UNION ALL
  -- One level deeper, extending the path.
  SELECT c.customer_id, ch.depth + 1, ch.path || ' → ' || c.name
  -- Follow the edges.
  FROM customers AS c INNER JOIN chain AS ch ON c.referred_by = ch.customer_id
  -- The same safety limit.
  WHERE ch.depth < 10
-- End of the recursive definition.
)
-- The depth and the path.
SELECT depth, path
-- From the chains.
FROM chain
-- Only the deepest level that exists.
WHERE depth = (SELECT MAX(depth) FROM chain)
-- Alphabetically by path.
ORDER BY path;

-- Step 6 — a second graph: products are nodes, and two products are linked when they are in the same order.
-- The two product names and the number of orders that contain both.
SELECT p1.name AS product_a, p2.name AS product_b, COUNT(*) AS orders_together
-- x and y are two lines of the same order.
FROM order_lines AS x
-- The same order, a different product; '<' keeps each pair once (A-B, not also B-A).
INNER JOIN order_lines AS y ON y.order_id = x.order_id AND x.product_id < y.product_id
-- The names of the two products.
INNER JOIN products AS p1 ON p1.product_id = x.product_id
-- Second product's name.
INNER JOIN products AS p2 ON p2.product_id = y.product_id
-- One group per pair of products.
GROUP BY p1.name, p2.name
-- The strongest links first.
ORDER BY orders_together DESC, p1.name, p2.name
-- The top five pairs.
LIMIT 5;
-- The same questions in Cypher (Neo4j, or Apache AGE inside PostgreSQL) — for comparison, not run here:
-- Step 3: MATCH p = (v:Customer {name: 'Víctor Cano'})-[:REFERRED*1..]->(c:Customer) RETURN c.name, length(p) AS depth ORDER BY depth
-- Step 6: MATCH (a:Product)<-[:CONTAINS]-(o:Order)-[:CONTAINS]->(b:Product) WHERE a.product_id < b.product_id
--         RETURN a.name, b.name, count(o) AS together ORDER BY together DESC LIMIT 5   (Step 6 above keeps each pair once with product_id)
