-- Q6: Payment Method Preferences by State
-- Business question:
-- Analyse payment method preferences across each state.
-- For each state, show the transaction count and total amount for each method
-- and identify the most popular method per state.
--
-- Assumption:
-- Transactions include all payments for orders that were not Cancelled.

WITH payment_metrics AS (
    SELECT
        c.state,
        p.payment_method,
        COUNT(p.payment_id) AS transaction_count,
        SUM(p.amount) AS total_amount
    FROM payments p
    JOIN orders o ON p.order_id = o.order_id
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status NOT IN ('Cancelled')
    GROUP BY 1, 2
),
popularity AS (
    SELECT
        *,
        RANK() OVER(PARTITION BY state ORDER BY transaction_count DESC) as rnk
    FROM payment_metrics
)
SELECT
    state,
    payment_method,
    transaction_count,
    ROUND(total_amount::numeric, 2) AS total_amount,
    CASE WHEN rnk = 1 THEN 'Most Popular' ELSE NULL END AS popularity_flag
FROM popularity
ORDER BY state, transaction_count DESC;
