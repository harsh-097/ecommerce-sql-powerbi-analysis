-- ============================================================
-- 03_revenue_analysis.sql
-- Business questions:
--   Where does the money come from? Which states, months, categories?
-- Revenue = sum of payments on DELIVERED orders.
-- ============================================================

-- Q1. Headline KPIs
WITH order_revenue AS (
    SELECT order_id, SUM(payment_value) AS revenue
    FROM order_payments
    GROUP BY order_id
)
SELECT COUNT(*)                             AS delivered_orders,
       COUNT(DISTINCT c.customer_unique_id) AS customers,
       ROUND(SUM(r.revenue), 2)             AS total_revenue,
       ROUND(AVG(r.revenue), 2)             AS avg_order_value
FROM orders o
JOIN customers c     ON c.customer_id = o.customer_id
JOIN order_revenue r ON r.order_id    = o.order_id
WHERE o.order_status = 'delivered';


-- Q2. Which states bring the most revenue?
--     Window functions give each state's share and the running (cumulative) share.
WITH state_revenue AS (
    SELECT c.customer_state,
           COUNT(DISTINCT o.order_id) AS orders,
           SUM(p.payment_value)       AS revenue
    FROM orders o
    JOIN customers c      ON c.customer_id = o.customer_id
    JOIN order_payments p ON p.order_id    = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_state
)
SELECT RANK() OVER (ORDER BY revenue DESC)                                       AS rank,
       customer_state,
       orders,
       ROUND(revenue, 2)                                                         AS revenue,
       ROUND(revenue / orders, 2)                                                AS avg_order_value,
       ROUND(100 * revenue / SUM(revenue) OVER (), 2)                            AS pct_of_revenue,
       ROUND(100 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 2) AS cumulative_pct
FROM state_revenue
ORDER BY revenue DESC;


-- Q3. Monthly revenue trend with month-over-month growth (LAG window function)
--     Limited to Jan 2017 - Aug 2018 (other months are incomplete).
WITH monthly AS (
    SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
           COUNT(DISTINCT o.order_id)                            AS orders,
           SUM(p.payment_value)                                  AS revenue
    FROM orders o
    JOIN order_payments p ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
    GROUP BY 1
)
SELECT month,
       orders,
       ROUND(revenue, 2)                                                   AS revenue,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month))
                 / LAG(revenue) OVER (ORDER BY month), 1)                  AS mom_growth_pct
FROM monthly
ORDER BY month;


-- Q4. Top 10 product categories by sales (item price, in English)
SELECT COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
       COUNT(*)                  AS items_sold,
       ROUND(SUM(oi.price), 2)   AS sales,
       ROUND(AVG(oi.price), 2)   AS avg_item_price
FROM order_items oi
JOIN orders o        ON o.order_id   = oi.order_id
JOIN products p      ON p.product_id = oi.product_id
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY 1
ORDER BY sales DESC
LIMIT 10;


-- Q5. Best-selling category in each of the top 5 states (ROW_NUMBER per state)
WITH state_category AS (
    SELECT c.customer_state,
           COALESCE(t.product_category_name_english, 'unknown') AS category,
           SUM(oi.price)                                        AS sales
    FROM order_items oi
    JOIN orders o     ON o.order_id    = oi.order_id
    JOIN customers c  ON c.customer_id = o.customer_id
    JOIN products p   ON p.product_id  = oi.product_id
    LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY 1, 2
),
ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY customer_state ORDER BY sales DESC) AS rn
    FROM state_category
)
SELECT customer_state, category, ROUND(sales, 2) AS sales
FROM ranked
WHERE rn = 1
  AND customer_state IN ('SP', 'RJ', 'MG', 'RS', 'PR')
ORDER BY sales DESC;


-- Q6. How do customers pay?
SELECT p.payment_type,
       COUNT(*)                                            AS payments,
       ROUND(SUM(p.payment_value), 2)                      AS value,
       ROUND(100 * SUM(p.payment_value) / SUM(SUM(p.payment_value)) OVER (), 2) AS pct_of_value,
       ROUND(AVG(p.payment_installments), 1)               AS avg_installments
FROM order_payments p
JOIN orders o ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY value DESC;
