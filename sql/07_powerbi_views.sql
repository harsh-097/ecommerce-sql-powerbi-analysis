-- ============================================================
-- 07_powerbi_views.sql
-- Clean, ready-to-use views for the Power BI dashboard.
-- Every view is pre-aggregated to the right level so Power BI
-- never double-counts (one row per order, one row per item).
-- Run 06_rfm_segmentation.sql first (it creates vw_customer_rfm).
-- ============================================================

DROP VIEW IF EXISTS vw_orders;
DROP VIEW IF EXISTS vw_order_items;

-- One row per order: the main "fact" table for the dashboard
CREATE VIEW vw_orders AS
WITH pay AS (
    SELECT order_id,
           SUM(payment_value)                                        AS order_revenue,
           MAX(payment_installments)                                 AS installments,
           (ARRAY_AGG(payment_type ORDER BY payment_value DESC))[1]  AS main_payment_type
    FROM order_payments
    GROUP BY order_id
),
items AS (
    SELECT order_id,
           COUNT(*)           AS item_count,
           SUM(price)         AS items_value,
           SUM(freight_value) AS freight_value
    FROM order_items
    GROUP BY order_id
),
rev AS (
    SELECT order_id, ROUND(AVG(review_score), 1) AS review_score
    FROM order_reviews
    GROUP BY order_id
)
SELECT o.order_id,
       c.customer_unique_id,
       c.customer_city,
       c.customer_state,
       o.order_status,
       o.order_purchase_timestamp,
       o.order_purchase_timestamp::date                                   AS purchase_date,
       DATE_TRUNC('month', o.order_purchase_timestamp)::date              AS purchase_month,
       pay.order_revenue,
       pay.main_payment_type,
       pay.installments,
       items.item_count,
       items.items_value,
       items.freight_value,
       o.order_delivered_customer_date,
       o.order_estimated_delivery_date,
       o.order_delivered_customer_date::date - o.order_purchase_timestamp::date      AS delivery_days,
       o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date AS days_vs_estimate,
       CASE WHEN o.order_delivered_customer_date IS NULL THEN NULL
            WHEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date THEN 'Late'
            ELSE 'On time' END                                            AS delivery_status,
       CASE WHEN o.order_delivered_customer_date IS NULL THEN NULL
            WHEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date <= -8 THEN '1. 8+ days early'
            WHEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date <= -1 THEN '2. 1-7 days early'
            WHEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date =   0 THEN '3. On the day'
            WHEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date <=  3 THEN '4. 1-3 days late'
            WHEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date <=  7 THEN '5. 4-7 days late'
            WHEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date <= 14 THEN '6. 8-14 days late'
            ELSE '7. 15+ days late' END                                   AS delivery_bucket,
       rev.review_score
FROM orders o
JOIN customers c   ON c.customer_id   = o.customer_id
LEFT JOIN pay      ON pay.order_id    = o.order_id
LEFT JOIN items    ON items.order_id  = o.order_id
LEFT JOIN rev      ON rev.order_id    = o.order_id;


-- One row per item sold: for category and seller charts
CREATE VIEW vw_order_items AS
SELECT oi.order_id,
       oi.order_item_id,
       oi.product_id,
       COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
       oi.seller_id,
       s.seller_state,
       c.customer_state,
       o.order_status,
       DATE_TRUNC('month', o.order_purchase_timestamp)::date AS purchase_month,
       oi.price,
       oi.freight_value
FROM order_items oi
JOIN orders o     ON o.order_id     = oi.order_id
JOIN customers c  ON c.customer_id  = o.customer_id
JOIN products p   ON p.product_id   = oi.product_id
JOIN sellers s    ON s.seller_id    = oi.seller_id
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name;


-- Quick check: row counts must match the base tables (no double-counting)
SELECT 'vw_orders' AS view_name, COUNT(*) AS rows, (SELECT COUNT(*) FROM orders) AS expected FROM vw_orders
UNION ALL
SELECT 'vw_order_items', COUNT(*), (SELECT COUNT(*) FROM order_items) FROM vw_order_items;
