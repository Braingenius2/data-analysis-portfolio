-- Q3: Seller Fulfilment Efficiency
-- Business question:
-- Calculate the average time in hours between order placement and delivery
-- for each seller. Return the top 20 sellers with the fastest average
-- fulfilment times among sellers who have completed at least 20 orders.
-- Include their total completed orders and average customer rating.
--
-- Assumption:
-- Completed orders means Delivered orders with a recorded delivery_date.

WITH seller_fulfilment AS (
    SELECT
        seller_id,
        COUNT(DISTINCT order_id) AS completed_orders,
        AVG(EXTRACT(EPOCH FROM (delivery_date::timestamp - order_date::timestamp)) / 3600.0) AS avg_fulfilment_hours
    FROM orders
    WHERE order_status = 'Delivered'
      AND delivery_date IS NOT NULL
    GROUP BY seller_id
),
seller_ratings AS (
    SELECT
        p.seller_id,
        AVG(r.rating::numeric) AS avg_customer_rating
    FROM products p
    JOIN reviews r
        ON p.product_id = r.product_id
    WHERE r.rating IS NOT NULL
    GROUP BY p.seller_id
)
SELECT
    sf.seller_id,
    s.seller_name,
    sf.completed_orders,
    ROUND(sf.avg_fulfilment_hours::numeric, 2) AS avg_fulfilment_hours,
    ROUND(sr.avg_customer_rating::numeric, 2) AS avg_customer_rating
FROM seller_fulfilment sf
JOIN sellers s
    ON sf.seller_id = s.seller_id
LEFT JOIN seller_ratings sr
    ON sf.seller_id = sr.seller_id
WHERE sf.completed_orders >= 20
ORDER BY avg_fulfilment_hours ASC, completed_orders DESC, s.seller_name
LIMIT 20;
