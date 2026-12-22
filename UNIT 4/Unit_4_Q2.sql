-- Name        : Kishlay Raj
-- Roll Number : RU-25-10688
-- Unit Number : 4
-- Question No : 4.2
-- Title       : Normalization Case Study: 1NF to BCNF
-- Platform    : PostgreSQL 16 (run with psql)

SET client_min_messages = notice;
DROP SCHEMA IF EXISTS q42 CASCADE;
CREATE SCHEMA q42;
SET search_path TO q42;

/*
# Q4.2 Normalization

## Anomalies in the single table
- **Insertion:** a new product or customer cannot be stored without an order.
- **Deletion:** deleting order 3 also loses the Monitor product.
- **Update:** a customer's city must be changed in many rows, or data becomes inconsistent.

## FDs
- Order_ID → Order_Date, Customer_ID
- Customer_ID → Customer_Name, Customer_City
- Product_ID → Product_Name, Unit_Price
- Order_ID, Product_ID → Quantity

Candidate key: **(Order_ID, Product_ID)**

## Steps
- **1NF:** atomic values, one product per row.
- **2NF:** remove partial dependencies: Order(**Order_ID**, Order_Date, Customer_ID, Customer_Name, Customer_City), Product(**Product_ID**, Product_Name, Unit_Price), Order_Item(**Order_ID, Product_ID**, Quantity).
- **3NF:** remove Order_ID → Customer_ID → Name, City: Customer(**Customer_ID**, Customer_Name, Customer_City), Orders(**Order_ID**, Order_Date, Customer_ID).
- **BCNF:** in every table each determinant is a key, so no further decomposition is needed.

## Lossless join and dependency preservation
Each split shares an attribute that is a key of one side (Customer_ID, Order_ID, Product_ID), so the join is lossless. The script confirms it with `EXCEPT` (0 rows both ways). Every FD lies wholly inside one table, so all are preserved.

Assumption: Unit_Price is the product's fixed price. If price can differ by order, it belongs in Order_Item.
*/

-- Unnormalized data (repeating groups stored as arrays)
CREATE TABLE unf (order_id INT, order_date DATE, customer_id INT, customer_name TEXT, customer_city TEXT,
  product_ids INT[], product_names TEXT[], unit_prices NUMERIC[], quantities INT[]);
INSERT INTO unf VALUES
 (1,'2026-11-01',10,'Aman','Durg','{100,200}','{Mouse,Keyboard}','{600,900}','{2,1}'),
 (2,'2026-11-03',20,'Neha','Raipur','{100}','{Mouse}','{600}','{1}'),
 (3,'2026-11-05',10,'Aman','Durg','{300}','{Monitor}','{8000}','{1}');

-- 1NF: one atomic value per cell, key (order_id, product_id)
CREATE TABLE nf1 AS
  SELECT order_id, order_date, customer_id, customer_name, customer_city, t.*
  FROM unf, unnest(product_ids, product_names, unit_prices, quantities) AS t(product_id, product_name, unit_price, quantity);
ALTER TABLE nf1 ADD PRIMARY KEY (order_id, product_id);
SELECT * FROM nf1 ORDER BY order_id, product_id;

-- Update anomaly demonstration: one copy of the city changes, the other does not
BEGIN;
UPDATE nf1 SET customer_city = 'Bhilai' WHERE order_id = 1;
SELECT DISTINCT customer_id, customer_city FROM nf1 WHERE customer_id = 10;
ROLLBACK;

-- 2NF: remove partial dependencies
CREATE TABLE order_2nf AS SELECT DISTINCT order_id, order_date, customer_id, customer_name, customer_city FROM nf1;
CREATE TABLE product AS SELECT DISTINCT product_id, product_name, unit_price FROM nf1;
CREATE TABLE order_item AS SELECT order_id, product_id, quantity FROM nf1;

-- 3NF (also BCNF): remove the transitive dependency
CREATE TABLE customer AS SELECT DISTINCT customer_id, customer_name, customer_city FROM order_2nf;
CREATE TABLE orders AS SELECT order_id, order_date, customer_id FROM order_2nf;
DROP TABLE order_2nf;

ALTER TABLE customer ADD PRIMARY KEY (customer_id);
ALTER TABLE product  ADD PRIMARY KEY (product_id);
ALTER TABLE orders   ADD PRIMARY KEY (order_id), ADD FOREIGN KEY (customer_id) REFERENCES customer;
ALTER TABLE order_item ADD PRIMARY KEY (order_id, product_id),
  ADD FOREIGN KEY (order_id) REFERENCES orders, ADD FOREIGN KEY (product_id) REFERENCES product;

SELECT * FROM customer ORDER BY 1;
SELECT * FROM product ORDER BY 1;
SELECT * FROM orders ORDER BY 1;
SELECT * FROM order_item ORDER BY 1,2;

-- Lossless join check: both differences must return 0 rows
CREATE VIEW rejoined AS
  SELECT order_id, order_date, customer_id, customer_name, customer_city, product_id, product_name, unit_price, quantity
  FROM order_item JOIN orders USING (order_id) JOIN customer USING (customer_id) JOIN product USING (product_id);
SELECT * FROM nf1 EXCEPT SELECT * FROM rejoined;
SELECT * FROM rejoined EXCEPT SELECT * FROM nf1;
