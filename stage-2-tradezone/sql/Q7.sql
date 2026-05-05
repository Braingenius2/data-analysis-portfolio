-- Q7: Review Ratings and Sales Performance
-- Business question:
-- Group products based on their average review rating into three categories:
-- High Rated (4.0+), Mid Rated (3.0-3.99), Low Rated (<3.0).
-- For each category, calculate the product count, total revenue and average unit price.
--
-- Assumption:
-- Revenue is recognized on all orders that were not Cancelled.

WITH product_ratings AS (
    SELECT
        product_id,
        AVG(rating::numeric) AS avg_rating
    FROM reviews
    WHERE rating IS NOT NULL
    GROUP BY product_id
),
product_metrics AS (
    SELECT
        p.product_id,
        COALESCE(pr.avg_rating, 0) AS avg_rating,
        p.unit_price,
        SUM(oi.line_total) AS revenue
    FROM products p
    LEFT JOIN product_ratings pr ON p.product_id = pr.product_id
    LEFT JOIN order_items oi ON p.product_id = oi.product_id
    LEFT JOIN orders o ON oi.order_id = o.order_id
    WHERE (o.order_status IS NULL OR o.order_status NOT IN ('Cancelled'))
    GROUP BY 1, 2, 3
),
segments AS (
    SELECT
        *,
        CASE
            WHEN avg_rating >= 4.0 THEN 'High Rated'
            WHEN avg_rating >= 3.0 THEN 'Mid Rated'
            ELSE 'Low Rated'
        END AS rating_category
    FROM product_metrics
)
SELECT
    rating_category,
    COUNT(DISTINCT product_id) AS product_count,
    ROUND(SUM(revenue)::numeric, 2) AS total_revenue,
    ROUND(AVG(unit_price)::numeric, 2) AS avg_unit_price
FROM segments
GROUP BY rating_category
ORDER BY total_revenue DESC;
