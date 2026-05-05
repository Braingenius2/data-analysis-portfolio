-- Q4: Quarterly Revenue Trends
-- Business question:
-- Compare quarterly revenue across 2023 and 2024.
-- For each quarter, calculate total revenue, average order value,
-- total number of orders, and identify the quarter with the strongest
-- revenue growth from 2023 to 2024.
--
-- Assumption:
-- Revenue is recognized on all orders that were not Cancelled.

WITH quarterly_metrics AS (
    SELECT
        EXTRACT(YEAR FROM order_date)::int AS yr,
        EXTRACT(QUARTER FROM order_date)::int AS qt,
        SUM(total_amount) AS revenue,
        AVG(total_amount) AS aov,
        COUNT(order_id) AS order_count
    FROM orders
    WHERE order_status NOT IN ('Cancelled')
    GROUP BY 1, 2
),
yoy_comparison AS (
    SELECT
        q24.qt,
        q23.revenue AS rev_2023,
        q24.revenue AS rev_2024,
        q24.revenue - q23.revenue AS growth_abs
    FROM quarterly_metrics q24
    JOIN quarterly_metrics q23 ON q24.qt = q23.qt AND q23.yr = 2023
    WHERE q24.yr = 2024
)
SELECT
    m.yr AS year,
    m.qt AS quarter,
    ROUND(m.revenue::numeric, 2) AS total_revenue,
    ROUND(m.aov::numeric, 2) AS avg_order_value,
    m.order_count AS total_orders,
    ROUND(yc.rev_2023::numeric, 2) AS revenue_2023,
    ROUND(yc.rev_2024::numeric, 2) AS revenue_2024,
    ROUND(yc.growth_abs::numeric, 2) AS yoy_growth_abs,
    ROUND((100.0 * yc.growth_abs / NULLIF(yc.rev_2023, 0))::numeric, 2) AS yoy_growth_pct,
    CASE 
        WHEN yc.growth_abs = (SELECT MAX(growth_abs) FROM yoy_comparison) THEN 'Strongest growth quarter'
        ELSE NULL
    END AS growth_flag
FROM quarterly_metrics m
LEFT JOIN yoy_comparison yc ON m.qt = yc.qt
ORDER BY m.yr, m.qt;
