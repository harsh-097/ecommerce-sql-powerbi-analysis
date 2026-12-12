-- ============================================================
-- 04_delivery_vs_reviews.sql
-- Business question: Do late deliveries cause bad reviews?
-- Late = delivered to the customer after the estimated delivery date.
-- Reviews are averaged per order first, so orders with 2 reviews are not double-counted.
-- ============================================================

-- Q1. Late vs on-time: share of orders and average review score
WITH delivered AS (
    SELECT order_id,
           CASE WHEN order_delivered_customer_date::date > order_estimated_delivery_date::date
                THEN 'Late' ELSE 'On time' END AS delivery_status
    FROM orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
),
order_reviews_avg AS (
    SELECT order_id, AVG(review_score) AS review_score
    FROM order_reviews
    GROUP BY order_id
)
SELECT d.delivery_status,
       COUNT(*)                                                  AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)        AS pct_of_orders,
       ROUND(AVG(r.review_score), 2)                             AS avg_review,
       ROUND(100.0 * AVG(CASE WHEN r.review_score <= 2 THEN 1 ELSE 0 END), 1) AS pct_bad_reviews_1_2_stars
FROM delivered d
JOIN order_reviews_avg r ON r.order_id = d.order_id
GROUP BY d.delivery_status
ORDER BY d.delivery_status;


-- Q2. The later the order, the worse the review? (days vs estimate, in buckets)
WITH delivered AS (
    SELECT order_id,
           order_delivered_customer_date::date - order_estimated_delivery_date::date AS days_vs_estimate
    FROM orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
),
order_reviews_avg AS (
    SELECT order_id, AVG(review_score) AS review_score
    FROM order_reviews
    GROUP BY order_id
),
bucketed AS (
    SELECT d.*, r.review_score,
           CASE WHEN days_vs_estimate <= -15 THEN '1. 15+ days early'
                WHEN days_vs_estimate <= -8  THEN '2. 8-14 days early'
                WHEN days_vs_estimate <= -1  THEN '3. 1-7 days early'
                WHEN days_vs_estimate =   0  THEN '4. On the estimated day'
                WHEN days_vs_estimate <=  3  THEN '5. 1-3 days late'
                WHEN days_vs_estimate <=  7  THEN '6. 4-7 days late'
                WHEN days_vs_estimate <= 14  THEN '7. 8-14 days late'
                ELSE                              '8. 15+ days late' END AS bucket
    FROM delivered d
    JOIN order_reviews_avg r ON r.order_id = d.order_id
)
SELECT bucket,
       COUNT(*)                                                               AS orders,
       ROUND(AVG(review_score), 2)                                            AS avg_review,
       ROUND(100.0 * AVG(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END), 1)   AS pct_bad_reviews
FROM bucketed
GROUP BY bucket
ORDER BY bucket;


-- Q3. Which states suffer the most late deliveries? (states with 500+ delivered orders)
SELECT c.customer_state,
       COUNT(*)                                                                    AS delivered_orders,
       ROUND(AVG(o.order_delivered_customer_date::date - o.order_purchase_timestamp::date), 1) AS avg_delivery_days,
       ROUND(100.0 * AVG(CASE WHEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
                              THEN 1 ELSE 0 END), 1)                               AS late_pct
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
HAVING COUNT(*) >= 500
ORDER BY late_pct DESC;


-- Q4. Overall review score distribution
SELECT review_score,
       COUNT(*)                                            AS reviews,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS pct
FROM order_reviews
GROUP BY review_score
ORDER BY review_score DESC;
