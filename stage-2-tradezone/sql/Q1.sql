-- Q1: Customer Acquisition & 30-Day Conversion
-- Business question:
-- Find the top 5 states by number of new customer sign-ups in 2024.
-- For each state, calculate what percentage of these new customers
-- made at least one purchase within their first 30 days of signing up.
--
-- Assumption:
-- A "purchase" includes any order that is not Cancelled.

WITH new_customers_2024 AS (
    SELECT
        customer_id,
        state,
        signup_date
    FROM customers
    WHERE signup_date >= '2024-01-01' AND signup_date <= '2024-12-31'
),
first_purchases AS (
    SELECT
        customer_id,
        MIN(order_date) as first_order_date
    FROM orders
    WHERE order_status NOT IN ('Cancelled')
    GROUP BY customer_id
)
SELECT
    nc.state,
    COUNT(nc.customer_id) AS new_customer_count,
    COUNT(fp.customer_id) AS converted_customers,
    ROUND(100.0 * COUNT(fp.customer_id) / COUNT(nc.customer_id), 2) AS conversion_pct_30d
FROM new_customers_2024 nc
LEFT JOIN first_purchases fp 
    ON nc.customer_id = fp.customer_id 
    AND fp.first_order_date <= nc.signup_date + INTERVAL '30 days'
GROUP BY nc.state
ORDER BY new_customer_count DESC, conversion_pct_30d DESC
LIMIT 5;
