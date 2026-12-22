-- Name        : Kishlay Raj
-- Roll Number : RU-25-10688
-- Unit Number : 3
-- Question No : 3.2
-- Title       : Retail Analytics using Joins, Subqueries and Aggregates
-- Platform    : PostgreSQL 16 (run with psql)

SET client_min_messages = notice;
DROP SCHEMA IF EXISTS q32 CASCADE;
CREATE SCHEMA q32;
SET search_path TO q32;

CREATE TABLE customer (customer_id INT PRIMARY KEY, name VARCHAR(40) NOT NULL, city VARCHAR(30));
CREATE TABLE product (product_id INT PRIMARY KEY, name VARCHAR(40) NOT NULL, category VARCHAR(30) NOT NULL, price NUMERIC(10,2) CHECK (price > 0));
CREATE TABLE orders (order_id INT PRIMARY KEY, customer_id INT NOT NULL REFERENCES customer, order_date DATE NOT NULL);
CREATE TABLE order_item (order_id INT REFERENCES orders, product_id INT REFERENCES product,
  quantity INT CHECK (quantity > 0), unit_price NUMERIC(10,2) NOT NULL, PRIMARY KEY (order_id, product_id));

INSERT INTO customer VALUES (1,'Aman','Durg'),(2,'Neha','Raipur'),(3,'Ravi','Bhilai'),(4,'Priya','Nagpur'),(5,'Kabir','Pune');
INSERT INTO product VALUES (1,'Laptop','Electronics',55000),(2,'Mouse','Electronics',600),(3,'Notebook','Stationery',60),
 (4,'Pen Pack','Stationery',120),(5,'Chair','Furniture',3500),(6,'Desk Lamp','Furniture',900);
INSERT INTO orders VALUES (101,1,'2026-09-05'),(102,2,'2026-09-18'),(103,1,'2026-10-02'),(104,3,'2026-10-20'),(105,4,'2026-11-11'),(106,2,'2026-12-01');
INSERT INTO order_item VALUES (101,1,1,55000),(101,2,2,600),(102,3,10,60),(102,4,3,120),(103,5,2,3500),(104,2,1,600),(104,3,5,60),(105,1,1,54000),(106,5,1,3500);

CREATE VIEW order_total AS
  SELECT o.order_id, o.customer_id, o.order_date, sum(i.quantity*i.unit_price) AS total
  FROM orders o JOIN order_item i USING (order_id) GROUP BY o.order_id;

-- 1. Customer-wise order totals (LEFT JOIN keeps customers without orders)
SELECT c.name, count(t.order_id) AS orders, coalesce(sum(t.total),0) AS total_spent
FROM customer c LEFT JOIN order_total t USING (customer_id) GROUP BY c.customer_id ORDER BY total_spent DESC;

-- 2. Products never ordered (correlated subquery)
SELECT p.name FROM product p WHERE NOT EXISTS (SELECT 1 FROM order_item i WHERE i.product_id = p.product_id);

-- 3. Highest value order (non-correlated subquery)
SELECT * FROM order_total WHERE total = (SELECT max(total) FROM order_total);

-- 4. Monthly revenue
SELECT to_char(order_date,'YYYY-MM') AS month, sum(total) AS revenue FROM order_total GROUP BY 1 ORDER BY 1;

-- 5. Category-wise sales above 1000 (HAVING)
SELECT p.category, sum(i.quantity) AS units, sum(i.quantity*i.unit_price) AS sales
FROM order_item i INNER JOIN product p USING (product_id)
GROUP BY p.category HAVING sum(i.quantity*i.unit_price) > 1000 ORDER BY sales DESC;

-- 6. Customers spending above the average of ordering customers
SELECT c.name, sum(t.total) AS spent FROM customer c JOIN order_total t USING (customer_id)
GROUP BY c.customer_id
HAVING sum(t.total) > (SELECT avg(s) FROM (SELECT sum(total) AS s FROM order_total GROUP BY customer_id) x);

-- 7. Latest order of each customer (correlated subquery)
SELECT c.name, o.order_id, o.order_date FROM orders o JOIN customer c USING (customer_id)
WHERE o.order_date = (SELECT max(o2.order_date) FROM orders o2 WHERE o2.customer_id = o.customer_id)
ORDER BY c.name;
