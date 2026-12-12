-- ============================================================
-- 05_customer_retention.sql
-- Business question: Which customers come back?
-- A "real" customer = customer_unique_id (customer_id changes with every order).
-- ============================================================

-- Q1. How many orders does each customer place?
WITH customer_orders AS (
    SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS orders
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT CASE WHEN orders >= 3 THEN '3+' ELSE orders::text END AS orders_per_customer,
       COUNT(*)                                              AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)    AS pct_of_customers
FROM customer_orders
GROUP BY 1
ORDER BY 1;


-- Q2. Revenue from one-time vs repeat customers
WITH order_revenue AS (
    SELECT order_id, SUM(payment_value) AS revenue
    FROM order_payments
    GROUP BY order_id
),
customer_summary AS (
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS orders,
           SUM(r.revenue)             AS revenue
    FROM orders o
    JOIN customers c     ON c.customer_id = o.customer_id
    JOIN order_revenue r ON r.order_id    = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT CASE WHEN orders = 1 THEN 'One-time' ELSE 'Repeat' END        AS customer_type,
       COUNT(*)                                                       AS customers,
       ROUND(SUM(revenue), 2)                                         AS revenue,
       ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 2)       AS pct_of_revenue,
       ROUND(SUM(revenue) / COUNT(*), 2)                              AS revenue_per_customer
FROM customer_summary
GROUP BY 1;


-- Q3. How long until a customer comes back? (days between 1st and 2nd order)
WITH numbered AS (
    SELECT c.customer_unique_id,
           o.order_purchase_timestamp,
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS order_number,
           LAG(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS previous_order
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
second_orders AS (
    SELECT order_purchase_timestamp::date - previous_order::date AS days_to_return
    FROM numbered
    WHERE order_number = 2
)
SELECT COUNT(*)                                                         AS customers_who_returned,
       ROUND(AVG(days_to_return), 1)                                    AS avg_days_to_return,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY days_to_return)      AS median_days_to_return,
       ROUND(100.0 * AVG(CASE WHEN days_to_return = 0 THEN 1 ELSE 0 END), 1) AS pct_same_day
FROM second_orders;


-- Q4. Do happy customers come back more? (first-order review score vs repeat rate)
WITH first_orders AS (
    SELECT c.customer_unique_id,
           o.order_id,
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS order_number,
           COUNT(*)     OVER (PARTITION BY c.customer_unique_id)                                     AS total_orders
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
first_review AS (
    SELECT order_id, ROUND(AVG(review_score)) AS review_score
    FROM order_reviews
    GROUP BY order_id
)
SELECT r.review_score                                                      AS first_order_review,
       COUNT(*)                                                            AS customers,
       ROUND(100.0 * AVG(CASE WHEN f.total_orders > 1 THEN 1 ELSE 0 END), 2) AS pct_came_back
FROM first_orders f
JOIN first_review r ON r.order_id = f.order_id
WHERE f.order_number = 1
GROUP BY r.review_score
ORDER BY r.review_score DESC;
