DROP DATABASE IF EXISTS shopkart;
CREATE DATABASE shopkart;
USE shopkart;

CREATE TABLE customers (
  customer_id VARCHAR(20),
  first_name  VARCHAR(50),
  last_name   VARCHAR(50),
  email       VARCHAR(100),
  gender      VARCHAR(5),
  age         VARCHAR(10),
  city        VARCHAR(50),
  state       VARCHAR(50),
  signup_date VARCHAR(20)
);

CREATE TABLE products (
  product_id   VARCHAR(20),
  product_name VARCHAR(100),
  category     VARCHAR(50),
  sub_category VARCHAR(50),
  brand        VARCHAR(50),
  unit_price   VARCHAR(20),
  cost_price   VARCHAR(20)
);

CREATE TABLE orders (
  order_id       VARCHAR(20),
  customer_id    VARCHAR(20),
  order_date     VARCHAR(20),
  order_status   VARCHAR(20),
  payment_method VARCHAR(30),
  discount_pct   VARCHAR(10),
  delivery_date  VARCHAR(20)
);

CREATE TABLE order_items (
  order_item_id VARCHAR(20),
  order_id      VARCHAR(20),
  product_id    VARCHAR(20),
  quantity      VARCHAR(10),
  selling_price VARCHAR(20)
);

CREATE TABLE returns (
  return_id     VARCHAR(20),
  order_item_id VARCHAR(20),
  return_date   VARCHAR(20),
  return_reason VARCHAR(50)
);

SELECT * FROM customers;
SELECT * FROM orders;
SELECT * FROM order_items;
SELECT * FROM products;
SELECT * FROM returns;

-- 1. Find the number of NULLs in each column of customers.
SELECT COUNT(*) AS total_rows,
	   COUNT(*)-COUNT(first_name) AS first_name_null,
       COUNT(*)-COUNT(last_name)AS last_name_null,
       COUNT(*)-COUNT(email) AS email_null,
       COUNT(*)-COUNT(gender) AS gender_null,
       COUNT(*)-COUNT(age) AS age_null,
       COUNT(*)-COUNT(city) AS city_null,
       COUNT(*)-COUNT(state) AS state_null,
       COUNT(*)-COUNT(signup_date) AS signup_date_null
FROM customers;

-- 2. Standardise the city column (trim whitespace and fix casing). How many distinct cities 
-- are there before and after?
SELECT CONCAT(UPPER(LEFT(TRIM(city),1)),LOWER(SUBSTRING(TRIM(city),2)))
FROM customers;
SET SQL_SAFE_UPDATES = 0;
UPDATE customers
SET city = CONCAT(UPPER(LEFT(TRIM(city),1)),LOWER(SUBSTRING(TRIM(city),2)));
SET SQL_SAFE_UPDATES = 1;

-- 2. Find customers who have never placed an order.
SELECT t1.customer_id,t1.first_name,t1.last_name
FROM customers AS t1
LEFT JOIN
orders AS t2
on t1.customer_id=t2.customer_id
WHERE t2.order_id IS NULL;

-- If want to find the percentage of customers who have not ordered then
SELECT COUNT(*) AS never_ordered,COUNT(*)/(SELECT COUNT(*) FROM customers) 
AS pct_no_order_placed
FROM customers AS t1
LEFT JOIN orders AS t2
ON t1.customer_id=t2.customer_id
WHERE t2.order_id is NULL;


-- 4. Find duplicate or suspicious records, such as orders whose delivery_date is earlier 
-- than order_date.
-- Check 1: Delivery before order date
SELECT *
FROM orders 
WHERE delivery_date<order_date;

-- Check 2: Duplicate customers
SELECT email,COUNT(*) AS count
FROM customers 
WHERE email IS NOT NULL
GROUP BY email
HAVING COUNT(*)>1;

-- Check 3: Duplicate orders or order items
SELECT order_id,customer_id,payment_method
FROM orders
GROUP BY order_id,customer_id,payment_method
HAVING COUNT(*)>1;

-- Check 4: Other suspicious values
-- Orders placed before the customer signed up
SELECT t1.customer_id,t1.first_name,t1.last_name,t1.signup_date,t2.order_date
FROM customers AS t1
JOIN orders AS t2
ON t1.customer_id=t2.customer_id
WHERE t2.order_date<t1.signup_date;

-- Delivered orders with no delivery date
SELECT customer_id
FROM orders
WHERE order_status="Delivered"
AND delivery_date IS NULL;

-- Invalid quantities, prices or discounts
SELECT order_item_id 
FROM order_items
WHERE quantity<=0 OR selling_price<=0;

SELECT order_id
FROM orders 
WHERE discount_pct<0 OR discount_pct>100;

-- Returns recorded before the order was delivered
SELECT t3.return_id,return_date,t1.delivery_date
FROM orders AS t1
JOIN order_items AS t2
ON t1.order_id=t2.order_id
JOIN returns AS t3
ON t2.order_item_id=t3.order_item_id
WHERE t1.delivery_date>t3.return_date;

-- 5. What is the total revenue per year?
-- Revenue = quantity * selling_price * (1 - discount_pct/100), for non-cancelled orders only.
SELECT YEAR(t1.order_date) AS order_year,ROUND(SUM(t2.quantity*t2.selling_price*(1-t1.discount_pct/100)),2) AS revenue
FROM orders AS t1
JOIN order_items AS t2
ON t1.order_id=t2.order_id
WHERE t1.order_status!="Cancelled"
GROUP BY YEAR(t1.order_date)
ORDER BY order_year;

-- 6. What are the monthly revenue and order count for 2025?
SELECT MONTHNAME(t1.order_date) AS month_name,MONTH(t1.order_date) AS month_number,
COUNT(DISTINCT t1.order_id) AS order_count,
ROUND(SUM(t2.quantity*t2.selling_price*(1-t1.discount_pct/100)),2) AS monthly_revenue
FROM orders AS t1
JOIN order_items AS t2
ON t1.order_id=t2.order_id
WHERE YEAR(t1.order_date)=2025 AND t1.order_status<>"Cancelled"
GROUP BY MONTH(t1.order_date),MONTHNAME(t1.order_date)
ORDER BY month_number;

-- 7. What is the average order value (AOV) by payment method?
SELECT t1.payment_method,
ROUND(SUM(t2.quantity*t2.selling_price*(1-t1.discount_pct/100))/COUNT(DISTINCT t1.order_id),2) AS AOV_by_payment_method
FROM orders AS t1
JOIN order_items as t2
ON t1.order_id=t2.order_id
WHERE order_status<>"Cancelled"
GROUP by t1.payment_method;

-- 8. Which 5 products generate the most profit (selling price minus cost price)?
SELECT 
t3.product_id,t3.product_name,SUM(t2.quantity*(t2.selling_price*(1-t1.discount_pct/100)-t3.cost_price))
AS profit_by_product
FROM orders AS t1
JOIN order_items AS t2
ON t1.order_id=t2.order_id
JOIN products AS t3
ON t2.product_id=t3.product_id
WHERE t1.order_status<>"Cancelled"
GROUP BY t3.product_id,t3.product_name
ORDER BY profit_by_product DESC 
LIMIT 5;

-- 9. Which category has the highest cancellation rate?
SELECT t3.category,COUNT(DISTINCT t1.order_id) AS total_orders,
COUNT(DISTINCT CASE WHEN t1.order_status="Cancelled" THEN t1.order_id END) AS cancelled_orders,
ROUND(COUNT(DISTINCT CASE WHEN t1.order_status="Cancelled" THEN t1.order_id END)*100.0/
COUNT(DISTINCT t1.order_id),2) AS cancellation_rate
FROM orders AS t1
JOIN order_items AS t2
ON t1.order_id=t2.order_id
JOIN products AS t3
ON t2.product_id=t3.product_id
GROUP BY t3.category
ORDER BY cancellation_rate DESC;

-- 10. What percentage of orders were delivered late, taking more than 7 days?
SELECT ROUND(COUNT(order_id)*100/(SELECT COUNT(order_id) FROM orders WHERE delivery_date IS NOT NULL),2)
AS late_delivered_pct
FROM orders 
WHERE DATEDIFF(delivery_date,order_date)>7;

SELECT ROUND(AVG(DATEDIFF(t1.delivery_date, t1.order_date) > 7) * 100, 2) AS late_delivery_pct
FROM orders AS t1
WHERE t1.delivery_date IS NOT NULL;

-- 11. List the top 10 customers by lifetime spend, with their city.
SELECT t1.customer_id,t1.first_name,t1.last_name,t1.city,
ROUND(SUM(t3.quantity*t3.selling_price*(1-t2.discount_pct/100)),2) AS lifetime_spend
FROM customers AS t1
JOIN orders AS t2
ON t1.customer_id=t2.customer_id
JOIN order_items AS t3
ON t2.order_id=t3.order_id
WHERE t2.order_status<>"Cancelled"
GROUP BY t1.customer_id,t1.first_name,t1.last_name,t1.city
ORDER BY lifetime_spend DESC
LIMIT 10;

-- 12. Which city has the highest revenue per customer?
SELECT t1.city,
COUNT(DISTINCT t1.customer_id) AS buying_customers,
ROUND(SUM(t3.quantity*t3.selling_price*(1-t2.discount_pct/100)),2)  AS total_revenue,
ROUND(SUM(t3.quantity*t3.selling_price*(1-t2.discount_pct/100))/COUNT(DISTINCT t1.customer_id),2) 
AS revenue_per_customer
FROM customers AS t1
JOIN orders AS t2
ON t1.customer_id=t2.customer_id
JOIN order_items AS t3
ON t2.order_id=t3.order_id
WHERE t2.order_status<>"Cancelled"
GROUP BY t1.city
ORDER BY revenue_per_customer DESC;

-- 13. Find products that have never been returned.
SELECT t1.product_id,t1.product_name
FROM products AS t1
LEFT JOIN order_items AS t2
ON t1.product_id=t2.product_id
LEFT JOIN returns AS t3
ON t2.order_item_id=t3.order_item_id
GROUP BY t1.product_id,t1.product_name
HAVING COUNT(t3.return_id)=0;

-- 14. What is the return rate (%) per category and the most common return reason for each?
WITH rates AS (
  SELECT t1.category,
         COUNT(t2.order_item_id) AS items_sold,
         COUNT(t3.return_id) AS items_returned,
         ROUND(COUNT(t3.return_id) * 100.0 / COUNT(t2.order_item_id), 2) AS return_rate_pct
  FROM products AS t1
  JOIN order_items AS t2 ON t1.product_id = t2.product_id
  LEFT JOIN returns AS t3 ON t2.order_item_id = t3.order_item_id
  GROUP BY t1.category
),
reasons AS (
  SELECT t1.category, t3.return_reason, COUNT(*) AS cnt,
         ROW_NUMBER() OVER (PARTITION BY t1.category ORDER BY COUNT(*) DESC) AS rn
  FROM products AS t1
  JOIN order_items AS t2 ON t1.product_id = t2.product_id
  JOIN returns AS t3 ON t2.order_item_id = t3.order_item_id
  GROUP BY t1.category, t3.return_reason
)
SELECT t1.category, t1.items_sold, t1.items_returned, t1.return_rate_pct,
       t2.return_reason AS top_return_reason, t2.cnt AS reason_count
FROM rates AS t1
JOIN reasons AS t2 ON t1.category = t2.category AND t2.rn = 1
ORDER BY t1.return_rate_pct DESC;

-- 15. Find customers who ordered in 2024 but not in 2025 (churned).
SELECT t1.customer_id,t1.first_name,t1.last_name,t1.city,
SUM(CASE WHEN YEAR(t2.order_date)=2024 THEN 1 ELSE 0 END) AS 2024_order_counts,
SUM(CASE WHEN YEAR(t2.order_date)=2025 THEN 1 ELSE 0 END) AS 2025_order_counts
FROM customers AS t1
JOIN orders AS t2
ON t1.customer_id=t2.customer_id
WHERE t2.order_status<>"Cancelled"
GROUP BY t1.customer_id,t1.first_name,t1.last_name,t1.city
HAVING SUM(CASE WHEN YEAR(t2.order_date)=2024 THEN 1 ELSE 0 END)>0
AND SUM(CASE WHEN YEAR(t2.order_date)=2025 THEN 1 ELSE 0 END)=0;

-- 16. Which customers bought from all 4 categories?
SELECT t1.customer_id,t1.first_name,t1.last_name
FROM customers AS t1
JOIN orders AS t2
ON t1.customer_id=t2.customer_id
JOIN order_items AS t3
ON t2.order_id=t3.order_id
JOIN products AS t4
ON t3.product_id=t4.product_id
WHERE t2.order_status<>"Cancelled"
GROUP BY t1.customer_id,t1.first_name,t1.last_name
HAVING COUNT(DISTINCT t4.category)=4;

-- 17. Rank products within each category by revenue using DENSE_RANK.
SELECT t3.product_id,t3.product_name,t3.category,
ROUND(SUM(t2.quantity*t2.selling_price*(1-t1.discount_pct/100)),2) AS revenue,
DENSE_RANK() OVER
(PARTITION BY t3.category ORDER BY SUM(t2.quantity*t2.selling_price*(1-t1.discount_pct/100)) DESC) AS rnk
FROM orders AS t1
JOIN order_items AS t2
ON t1.order_id=t2.order_id
JOIN products AS t3
ON t2.product_id=t3.product_id
WHERE t1.order_status<>"Cancelled"
GROUP BY t3.product_id,t3.product_name,t3.category
ORDER BY t3.category,rnk;

-- 18. Calculate month-over-month revenue growth % with LAG.
WITH monthly as (
	SELECT DATE_FORMAT(t1.order_date,"%y-%m") AS ym,
    SUM(t2.quantity*t2.selling_price*(1-t1.discount_pct/100)) AS revenue
    FROM orders AS t1
    JOIN order_items AS t2
    ON t1.order_id=t2.order_id
    WHERE t1.order_status<>"Cancelled"
    GROUP BY DATE_FORMAT(t1.order_date,"%y-%m")
)
SELECT ym,ROUND(revenue,2) AS revenue,
ROUND(LAG(revenue) OVER(ORDER BY ym),2) AS previous_month_revenue,
ROUND((revenue-LAG(revenue) OVER (ORDER BY ym))*100/LAG(revenue) OVER(ORDER BY ym),2) 
AS mom_growth_pct
FROM monthly
ORDER BY ym;

-- 19. Calculate a 3-month moving average of revenue.
WITH monthly AS (
	SELECT DATE_FORMAT(t1.order_date,"%y-%m") AS ym,
	SUM(t2.quantity*t2.selling_price*(1-t1.discount_pct/100)) AS revenue
	FROM orders AS t1
	JOIN order_items AS t2
	ON t1.order_id=t2.order_id
	WHERE t1.order_status<>"Cancelled"
	GROUP BY DATE_FORMAT(t1.order_date,"%y-%m")
)
SELECT ym,
ROUND(revenue,2) AS revenue,
ROUND(CASE WHEN COUNT(*) OVER(ORDER BY ym ROWS BETWEEN 2 PRECEDING AND CURRENT ROW )=3
THEN AVG(revenue) OVER(ORDER BY ym ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) END,2) AS moving_average_3m
FROM monthly
ORDER BY ym;
	
-- 20. Calculate a running total of revenue per customer.
WITH cte AS(
	SELECT t1.customer_id,t1.first_name,t1.last_name,t2.order_date,t2.order_id,
    SUM(t3.quantity*t3.selling_price*(1-t2.discount_pct/100)) AS revenue
    FROM customers AS t1
    JOIN orders AS t2
    ON t1.customer_id=t2.customer_id
    JOIN order_items AS t3
    ON t2.order_id=t3.order_id
    WHERE t2.order_status<>"Cancelled"
    GROUP BY t1.customer_id,t1.first_name,t1.last_name,t2.order_date,t2.order_id
)
SELECT customer_id,first_name,last_name,order_date,order_id,
ROUND(revenue,2) AS revenue,
ROUND(SUM(revenue) OVER (PARTITION BY customer_id ORDER BY order_date,order_id
				   ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW),2) AS running_total
FROM cte AS t1
ORDER BY customer_id,order_date,order_id;
                   
-- 21. For each customer, find the days between consecutive orders.
SELECT t1.customer_id,t1.first_name,t1.last_name,t2.order_id,t2.order_date,
DATEDIFF(t2.order_date,LAG(t2.order_date) OVER(PARTITION BY t1.customer_id ORDER BY t2.order_date,t2.order_id))
FROM customers AS t1
JOIN orders AS t2
ON t1.customer_id=t2.customer_id
WHERE t2.order_status<>"Cancelled"
GROUP BY t1.customer_id,t1.first_name,t1.last_name,t2.order_id,t2.order_date
ORDER BY t1.customer_id,t2.order_date,t2.order_id;

-- 22.Compute the share of each category in total monthly revenue.
WITH cat_monthly AS (
	SELECT t3.category,DATE_FORMAT(t1.order_date,"%Y-%m") AS ym,
    SUM(t2.quantity*t2.selling_price*(1-t1.discount_pct/100)) AS revenue
    FROM orders AS t1
    JOIN order_items AS t2
    ON t1.order_id=t2.order_id
    JOIN products AS t3
    ON t2.product_id=t3.product_id
    WHERE t1.order_status<>"Cancelled"
    GROUP BY t3.category,DATE_FORMAT(t1.order_date,"%Y-%m")
)
SELECT category,ym,
ROUND(revenue,2) AS category_revenue,
ROUND(SUM(revenue) OVER (PARTITION BY ym),2) AS month_total,
ROUND(revenue*100/SUM(revenue) OVER (PARTITION BY ym),2) AS share_pct
FROM cat_monthly
ORDER BY ym,share_pct DESC;
