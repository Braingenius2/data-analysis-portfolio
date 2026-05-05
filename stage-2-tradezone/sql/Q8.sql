-- Q8: Top Seller Bonus Qualification
-- Business question:
-- Identify the top 10 sellers in 2024 by total revenue who completed at least 10 orders
-- and have an average customer rating of 4.0 or above.
--
-- Assumption:
-- "Completed orders" and "Total revenue" include all non-cancelled orders in 2024.

WITH seller_metrics AS (
    SELECT
        s.seller_id,
        s.seller_name,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(oi.line_total) AS total_revenue
    FROM sellers s
    JOIN orders o ON s.seller_id = o.seller_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_date >= '2024-01-01' AND o.order_date <= '2024-12-31'
      AND o.order_status NOT IN ('Cancelled')
    GROUP BY 1, 2
),
seller_ratings AS (
    SELECT
        p.seller_id,
        AVG(r.rating::numeric) AS avg_rating
    FROM products p
    JOIN reviews r ON p.product_id = r.product_id
    WHERE r.rating IS NOT NULL
    GROUP BY 1
)
SELECT
    m.seller_id,
    m.seller_name,
    m.total_orders,
    ROUND(r.avg_rating::numeric, 2) AS avg_rating,
    ROUND(m.total_revenue::numeric, 2) AS total_revenue
FROM seller_metrics m
JOIN seller_ratings r ON m.seller_id = r.seller_id
WHERE m.total_orders >= 10 AND r.avg_rating >= 4.0
ORDER BY total_revenue DESC
LIMIT 10;
