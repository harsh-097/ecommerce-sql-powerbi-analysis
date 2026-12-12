-- ============================================================
-- 06_rfm_segmentation.sql
-- Customer segmentation with RFM:
--   R = Recency   (days since last purchase; smaller is better)
--   F = Frequency (number of orders)
--   M = Monetary  (total money spent)
-- NTILE(5) splits customers into 5 equal groups (score 1-5).
-- ~97% of customers buy only once, so Frequency uses fixed rules instead of NTILE.
-- The result is saved as a VIEW so Power BI can use it.
-- ============================================================

DROP VIEW IF EXISTS vw_customer_rfm;

CREATE VIEW vw_customer_rfm AS
WITH order_revenue AS (
    SELECT order_id, SUM(payment_value) AS revenue
    FROM order_payments
    GROUP BY order_id
),
reference_date AS (
    -- "today" for the analysis = the day after the last order in the data
    SELECT (MAX(order_purchase_timestamp) + INTERVAL '1 day')::date AS ref_date
    FROM orders
),
rfm AS (
    SELECT c.customer_unique_id,
           MAX(c.customer_state)                                    AS customer_state,
           (SELECT ref_date FROM reference_date) - MAX(o.order_purchase_timestamp)::date AS recency_days,
           COUNT(DISTINCT o.order_id)                               AS frequency,
           ROUND(SUM(r.revenue), 2)                                 AS monetary
    FROM orders o
    JOIN customers c     ON c.customer_id = o.customer_id
    JOIN order_revenue r ON r.order_id    = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,   -- most recent = 5
           CASE WHEN frequency >= 3 THEN 5
                WHEN frequency  = 2 THEN 3
                ELSE 1 END                            AS f_score,
           NTILE(5) OVER (ORDER BY monetary)          AS m_score    -- biggest spender = 5
    FROM rfm
)
SELECT *,
       CASE
           WHEN f_score >= 3 AND r_score >= 4 THEN 'Champions'
           WHEN f_score >= 3                  THEN 'Loyal customers'
           WHEN r_score >= 4 AND m_score >= 4 THEN 'Promising big spenders'
           WHEN r_score >= 4                  THEN 'New customers'
           WHEN r_score <= 2 AND m_score >= 4 THEN 'At risk (high value)'
           WHEN r_score <= 2                  THEN 'Lost / hibernating'
           ELSE                                    'Need attention'
       END AS segment
FROM scored;


-- Segment summary: how big is each segment and how much is it worth?
SELECT segment,
       COUNT(*)                                                  AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)        AS pct_of_customers,
       ROUND(SUM(monetary), 2)                                   AS revenue,
       ROUND(100 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 2) AS pct_of_revenue,
       ROUND(AVG(recency_days), 0)                               AS avg_recency_days,
       ROUND(AVG(frequency), 2)                                  AS avg_orders,
       ROUND(AVG(monetary), 2)                                   AS avg_spend
FROM vw_customer_rfm
GROUP BY segment
ORDER BY revenue DESC;


-- Top 10 customers by lifetime spend (with rank)
SELECT DENSE_RANK() OVER (ORDER BY monetary DESC) AS rank,
       customer_unique_id, customer_state, frequency, monetary, recency_days, segment
FROM vw_customer_rfm
ORDER BY monetary DESC
LIMIT 10;
