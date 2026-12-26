-- Cleaning rules
--   * Keep delivered orders only (cancelled / unavailable orders are not sales).
--   * Keep Jan 2017 - Aug 2018. Months outside this range are almost empty.
--   * Revenue = item price. Freight is kept separately.
--   * customer_id is new for every order; customer_unique_id is the real person.

CREATE INDEX idx_items_order   ON order_items(order_id);
CREATE INDEX idx_reviews_order ON reviews(order_id);
CREATE INDEX idx_cust          ON customers(customer_id);
CREATE INDEX idx_products      ON products(product_id);

-- One row per order. Items and reviews are aggregated BEFORE joining,
-- otherwise orders with several items or reviews would be counted twice.
CREATE TABLE order_summary AS
WITH items AS (
    SELECT order_id, COUNT(*) AS items, SUM(price) AS revenue, SUM(freight_value) AS freight
    FROM order_items GROUP BY order_id
),
rev AS (
    SELECT order_id, AVG(review_score) AS review_score
    FROM reviews GROUP BY order_id
)
SELECT o.order_id,
       c.customer_unique_id,
       c.customer_state,
       o.order_purchase_timestamp                         AS purchased_at,
       strftime('%Y-%m', o.order_purchase_timestamp)      AS order_month,
       i.items, i.revenue, i.freight,
       r.review_score,
       julianday(o.order_delivered_customer_date)
         - julianday(o.order_purchase_timestamp)          AS delivery_days,
       CASE WHEN o.order_delivered_customer_date IS NULL THEN NULL
            WHEN date(o.order_delivered_customer_date) > date(o.order_estimated_delivery_date) THEN 1
            ELSE 0 END                                    AS is_late
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN items i     ON i.order_id = o.order_id
LEFT JOIN rev r  ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01';

CREATE UNIQUE INDEX idx_summary_order ON order_summary(order_id);
CREATE INDEX idx_summary_customer     ON order_summary(customer_unique_id);

-- One row per item sold, with the English category name.
CREATE VIEW item_sales AS
SELECT s.order_id, s.order_month, s.customer_state, oi.product_id, oi.price, oi.freight_value,
       COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category
FROM order_summary s
JOIN order_items oi ON oi.order_id = s.order_id
LEFT JOIN products p ON p.product_id = oi.product_id
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name;
