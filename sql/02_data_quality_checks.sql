-- ============================================================
-- 02_data_quality_checks.sql
-- Purpose: understand the data before analysing it
-- (date range, order statuses, missing values, duplicates)
-- ============================================================

-- 1. Date range covered by the data
SELECT MIN(order_purchase_timestamp) AS first_order,
       MAX(order_purchase_timestamp) AS last_order
FROM orders;

-- 2. Orders per month: shows that 2016 and Sep-Oct 2018 are almost empty,
--    so trend analysis uses Jan 2017 - Aug 2018 only
SELECT DATE_TRUNC('month', order_purchase_timestamp)::date AS month,
       COUNT(*) AS orders
FROM orders
GROUP BY 1
ORDER BY 1;

-- 3. Order status breakdown (only "delivered" orders count as real revenue)
SELECT order_status,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- 4. Delivered orders that are missing a delivery date
SELECT COUNT(*) AS delivered_without_date
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NULL;

-- 5. customer_id vs customer_unique_id
--    customer_id is new for EVERY order; customer_unique_id is the real person.
--    Repeat-customer analysis must use customer_unique_id.
SELECT COUNT(DISTINCT customer_id)        AS customer_ids,
       COUNT(DISTINCT customer_unique_id) AS real_customers
FROM customers;

-- 6. Orders with more than one review / payment / item (fan-out risk when joining)
SELECT 'orders with >1 review'  AS check_name, COUNT(*) AS n
FROM (SELECT order_id FROM order_reviews  GROUP BY order_id HAVING COUNT(*) > 1) x
UNION ALL
SELECT 'orders with >1 payment', COUNT(*)
FROM (SELECT order_id FROM order_payments GROUP BY order_id HAVING COUNT(*) > 1) x
UNION ALL
SELECT 'orders with >1 item',    COUNT(*)
FROM (SELECT order_id FROM order_items    GROUP BY order_id HAVING COUNT(*) > 1) x;

-- 7. Products with no category
SELECT COUNT(*) AS products_without_category
FROM products
WHERE product_category_name IS NULL;
