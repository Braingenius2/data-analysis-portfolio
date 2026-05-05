-- Q5: Customer Spend Segmentation
-- Business question:
-- Segment customers based on their total spend in 2024 into three groups:
-- High Spenders: >= N100,000, Medium Spenders: N50,000 - N99,999, Low Spenders: < N50,000.
-- For each group, calculate the customer count, average spend per customer and total revenue contribution.
--
-- Assumption:
-- Spend is calculated based on all orders that were not Cancelled in 2024.

WITH customer_spend AS (
    SELECT
        customer_id,
        SUM(total_amount) AS total_spend
    FROM orders
    WHERE order_date >= '2024-01-01' AND order_date <= '2024-12-31'
      AND order_status NOT IN ('Cancelled')
    GROUP BY customer_id
),
segments AS (
    SELECT
        customer_id,
        total_spend,
        CASE
            WHEN total_spend >= 100000 THEN 'High Spenders'
            WHEN total_spend >= 50000 THEN 'Medium Spenders'
            ELSE 'Low Spenders'
        END AS spend_segment
    FROM customer_spend
)
SELECT
    spend_segment,
    COUNT(customer_id) AS customer_count,
    ROUND(AVG(total_spend)::numeric, 2) AS avg_spend_per_customer,
    ROUND(SUM(total_spend)::numeric, 2) AS total_revenue_contribution
FROM segments
GROUP BY spend_segment
ORDER BY total_revenue_contribution DESC;
