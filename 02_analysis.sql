-- Business questions. Each query starts with "-- name:" so the notebook can load it.

-- name: kpis
SELECT COUNT(*)                                   AS orders,
       COUNT(DISTINCT customer_unique_id)         AS customers,
       ROUND(SUM(revenue), 2)                     AS revenue,
       ROUND(SUM(revenue) / COUNT(*), 2)          AS avg_order_value,
       ROUND(AVG(review_score), 2)                AS avg_review,
       ROUND(100.0 * AVG(is_late), 2)             AS late_pct,
       ROUND(AVG(delivery_days), 1)               AS avg_delivery_days
FROM order_summary;

-- name: monthly_sales
WITH m AS (
    SELECT order_month, COUNT(*) AS orders, SUM(revenue) AS revenue
    FROM order_summary GROUP BY order_month
)
SELECT order_month, orders, ROUND(revenue, 2) AS revenue,
       ROUND(100.0 * (revenue / LAG(revenue) OVER (ORDER BY order_month) - 1), 1) AS growth_pct
FROM m ORDER BY order_month;

-- name: yoy_growth
-- Same months in both years (Jan-Aug), so the comparison is fair.
SELECT substr(order_month, 1, 4) AS year, COUNT(*) AS orders, ROUND(SUM(revenue), 2) AS revenue
FROM order_summary
WHERE substr(order_month, 6, 2) <= '08'
GROUP BY year;

-- name: category_sales
WITH c AS (
    SELECT category, COUNT(*) AS items, SUM(price) AS revenue
    FROM item_sales GROUP BY category
)
SELECT category, items, ROUND(revenue, 2) AS revenue,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 2) AS share_pct,
       ROUND(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 2) AS cumulative_pct
FROM c ORDER BY revenue DESC;

-- name: state_sales
SELECT customer_state, COUNT(*) AS orders, ROUND(SUM(revenue), 2) AS revenue,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 2) AS share_pct,
       ROUND(100.0 * SUM(freight) / SUM(revenue), 1) AS freight_pct_of_price,
       ROUND(AVG(delivery_days), 1) AS avg_delivery_days,
       ROUND(100.0 * AVG(is_late), 1) AS late_pct
FROM order_summary GROUP BY customer_state ORDER BY revenue DESC;

-- name: repeat_customers
WITH c AS (
    SELECT customer_unique_id, COUNT(*) AS orders, SUM(revenue) AS revenue
    FROM order_summary GROUP BY customer_unique_id
)
SELECT CASE WHEN orders = 1 THEN 'One order' ELSE 'Repeat' END AS customer_type,
       COUNT(*) AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS customer_pct,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 2) AS revenue_pct,
       ROUND(AVG(revenue), 2) AS revenue_per_customer
FROM c GROUP BY customer_type;

-- name: spend_deciles
WITH c AS (
    SELECT customer_unique_id, SUM(revenue) AS revenue
    FROM order_summary GROUP BY customer_unique_id
), d AS (
    SELECT revenue, NTILE(10) OVER (ORDER BY revenue DESC, customer_unique_id) AS decile FROM c
)
SELECT decile, COUNT(*) AS customers, ROUND(AVG(revenue), 2) AS avg_spend,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 2) AS revenue_pct
FROM d GROUP BY decile ORDER BY decile;

-- name: late_vs_review
SELECT CASE is_late WHEN 1 THEN 'Late' ELSE 'On time' END AS delivery,
       COUNT(*) AS orders, ROUND(AVG(review_score), 2) AS avg_review,
       ROUND(100.0 * AVG(review_score <= 2), 1) AS low_review_pct
FROM order_summary
WHERE is_late IS NOT NULL AND review_score IS NOT NULL
GROUP BY is_late;

-- name: payment_types
SELECT p.payment_type, COUNT(DISTINCT p.order_id) AS orders,
       ROUND(SUM(p.payment_value), 2) AS paid,
       ROUND(100.0 * SUM(p.payment_value) / SUM(SUM(p.payment_value)) OVER (), 1) AS share_pct,
       ROUND(AVG(p.payment_installments), 1) AS avg_installments
FROM payments p JOIN order_summary s ON s.order_id = p.order_id
GROUP BY p.payment_type ORDER BY paid DESC;
