-- Q2: Product Performance
-- Business question:
-- Identify the top 10 products by total revenue in 2024.
-- Include product name, category, total revenue and total number of orders.
--
-- Assumption:
-- Revenue is recognized on all orders that were not Cancelled.

SELECT
    p.product_name,
    p.category,
    ROUND(SUM(oi.line_total)::numeric, 2) AS total_revenue,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
WHERE o.order_date >= '2024-01-01' AND o.order_date <= '2024-12-31'
  AND o.order_status NOT IN ('Cancelled')
GROUP BY p.product_name, p.category
ORDER BY total_revenue DESC NULLS LAST, total_orders DESC
LIMIT 10;
