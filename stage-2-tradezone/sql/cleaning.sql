-- ============================================================
-- Stage 2 Part A: Data Cleaning & Preparation
-- ============================================================

BEGIN;

-- 1. Preserve Raw Source Tables in 'raw' schema
DROP SCHEMA IF EXISTS raw CASCADE;
CREATE SCHEMA raw;

-- Move original tables to 'raw' schema
ALTER TABLE reviews SET SCHEMA raw;
ALTER TABLE payments SET SCHEMA raw;
ALTER TABLE order_items SET SCHEMA raw;
ALTER TABLE orders SET SCHEMA raw;
ALTER TABLE products SET SCHEMA raw;
ALTER TABLE sellers SET SCHEMA raw;
ALTER TABLE customers SET SCHEMA raw;

-- Drop existing public tables if they exist
DROP TABLE IF EXISTS reviews CASCADE;
DROP TABLE IF EXISTS payments CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS sellers CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS flag_order_total_mismatch CASCADE;
DROP TABLE IF EXISTS flag_invalid_ratings CASCADE;
DROP TABLE IF EXISTS flag_negative_product_prices CASCADE;
DROP TABLE IF EXISTS flag_excessive_discounts CASCADE;
DROP TABLE IF EXISTS audit_unresolved_missing_values CASCADE;

-- 2. Clean Customers (Deduplicated by Email)
CREATE TABLE customers AS
WITH dedupped AS (
    SELECT 
        *,
        ROW_NUMBER() OVER(PARTITION BY LOWER(BTRIM(email)) ORDER BY signup_date ASC, customer_id ASC) as rn
    FROM raw.customers
)
SELECT
    customer_id,
    INITCAP(BTRIM(first_name)) AS first_name,
    INITCAP(BTRIM(last_name)) AS last_name,
    LOWER(BTRIM(email)) AS email,
    CASE
        WHEN city IS NULL OR BTRIM(city) = '' THEN 'Unknown'
        WHEN LOWER(REGEXP_REPLACE(BTRIM(city), '[\s-]+', '', 'g')) = 'lagos' THEN 'Lagos'
        WHEN LOWER(REGEXP_REPLACE(BTRIM(city), '[\s-]+', '', 'g')) = 'abuja' THEN 'Abuja'
        WHEN LOWER(REGEXP_REPLACE(BTRIM(city), '[\s-]+', '', 'g')) = 'ibadan' THEN 'Ibadan'
        WHEN LOWER(REGEXP_REPLACE(BTRIM(city), '[\s-]+', '', 'g')) = 'kano' THEN 'Kano'
        WHEN LOWER(REGEXP_REPLACE(BTRIM(city), '[\s-]+', '', 'g')) = 'portharcourt' THEN 'Port Harcourt'
        ELSE INITCAP(BTRIM(city))
    END AS city,
    CASE
        WHEN state IS NULL OR BTRIM(state) = '' THEN 'Unknown'
        WHEN UPPER(BTRIM(state)) = 'FCT' THEN 'FCT'
        ELSE INITCAP(BTRIM(state))
    END AS state,
    signup_date::date AS signup_date,
    INITCAP(BTRIM(account_status)) AS account_status
FROM dedupped
WHERE rn = 1;

ALTER TABLE customers ADD PRIMARY KEY (customer_id);

-- 3. Clean Sellers (Robust City and Category mapping)
CREATE TABLE sellers AS
SELECT
    seller_id,
    INITCAP(BTRIM(seller_name)) AS seller_name,
    onboarding_date::date AS onboarding_date,
    CASE
        WHEN product_category IS NULL OR BTRIM(product_category) = '' THEN 'Unknown'
        WHEN LOWER(BTRIM(product_category)) LIKE 'elect%' THEN 'Electronics'
        WHEN LOWER(BTRIM(product_category)) LIKE 'fash%' THEN 'Fashion'
        WHEN LOWER(BTRIM(product_category)) LIKE 'beaut%' THEN 'Beauty & Personal Care'
        WHEN LOWER(BTRIM(product_category)) LIKE 'book%' THEN 'Books & Stationery'
        WHEN LOWER(BTRIM(product_category)) LIKE 'sport%' THEN 'Sports & Fitness'
        WHEN LOWER(BTRIM(product_category)) LIKE 'food%' THEN 'Food & Beverages'
        WHEN LOWER(BTRIM(product_category)) LIKE 'home%' THEN 'Home & Garden'
        ELSE INITCAP(BTRIM(product_category))
    END AS product_category,
    CASE
        WHEN city IS NULL OR BTRIM(city) = '' THEN 'Unknown'
        WHEN LOWER(REGEXP_REPLACE(BTRIM(city), '[\s-]+', '', 'g')) = 'lagos' THEN 'Lagos'
        WHEN LOWER(REGEXP_REPLACE(BTRIM(city), '[\s-]+', '', 'g')) = 'abuja' THEN 'Abuja'
        WHEN LOWER(REGEXP_REPLACE(BTRIM(city), '[\s-]+', '', 'g')) = 'ibadan' THEN 'Ibadan'
        WHEN LOWER(REGEXP_REPLACE(BTRIM(city), '[\s-]+', '', 'g')) = 'kano' THEN 'Kano'
        WHEN LOWER(REGEXP_REPLACE(BTRIM(city), '[\s-]+', '', 'g')) = 'portharcourt' THEN 'Port Harcourt'
        ELSE INITCAP(BTRIM(city))
    END AS city,
    CASE
        WHEN UPPER(BTRIM(state)) = 'FCT' THEN 'FCT'
        ELSE INITCAP(BTRIM(state))
    END AS state,
    INITCAP(BTRIM(account_status)) AS account_status
FROM raw.sellers;

ALTER TABLE sellers ADD PRIMARY KEY (seller_id);

-- 4. Clean Products (Robust Category mapping and Price backfilling)
CREATE TABLE products AS
WITH inferred_price AS (
    SELECT product_id, AVG(unit_price) as avg_p FROM raw.order_items GROUP BY 1
)
SELECT
    p.product_id,
    INITCAP(BTRIM(p.product_name)) AS product_name,
    CASE
        WHEN p.category IS NULL OR BTRIM(p.category) = '' THEN 'Unknown'
        WHEN LOWER(BTRIM(p.category)) LIKE 'elect%' THEN 'Electronics'
        WHEN LOWER(BTRIM(p.category)) LIKE 'fash%' THEN 'Fashion'
        WHEN LOWER(BTRIM(p.category)) LIKE 'beaut%' THEN 'Beauty & Personal Care'
        WHEN LOWER(BTRIM(p.category)) LIKE 'book%' THEN 'Books & Stationery'
        WHEN LOWER(BTRIM(p.category)) LIKE 'sport%' THEN 'Sports & Fitness'
        WHEN LOWER(BTRIM(p.category)) LIKE 'food%' THEN 'Food & Beverages'
        WHEN LOWER(BTRIM(p.category)) LIKE 'home%' THEN 'Home & Garden'
        ELSE INITCAP(BTRIM(p.category))
    END AS category,
    COALESCE(p.unit_price, ip.avg_p) AS unit_price,
    p.seller_id
FROM raw.products p
LEFT JOIN inferred_price ip ON p.product_id = ip.product_id;

ALTER TABLE products ADD PRIMARY KEY (product_id);

-- 5. Clean Orders
CREATE TABLE orders AS
SELECT
    order_id,
    customer_id,
    seller_id,
    order_date::date AS order_date,
    delivery_date::date AS delivery_date,
    INITCAP(BTRIM(order_status)) AS order_status,
    total_amount
FROM raw.orders;

ALTER TABLE orders ADD PRIMARY KEY (order_id);

-- 6. Clean Order Items (Backfill unit_price and line_total)
CREATE TABLE order_items AS
SELECT
    oi.item_id,
    oi.order_id,
    oi.product_id,
    oi.quantity,
    COALESCE(oi.unit_price, p.unit_price) AS unit_price,
    COALESCE(oi.line_total, oi.quantity * COALESCE(oi.unit_price, p.unit_price)) AS line_total
FROM raw.order_items oi
JOIN products p ON oi.product_id = p.product_id;

ALTER TABLE order_items ADD PRIMARY KEY (item_id);

-- 7. Clean Payments
CREATE TABLE payments AS
SELECT
    payment_id,
    order_id,
    INITCAP(BTRIM(payment_method)) AS payment_method,
    amount,
    payment_date::timestamp AS payment_date
FROM raw.payments;

ALTER TABLE payments ADD PRIMARY KEY (payment_id);

-- 8. Clean Reviews
CREATE TABLE reviews AS
SELECT
    review_id,
    product_id,
    customer_id,
    order_id,
    CASE WHEN rating BETWEEN 1 AND 5 THEN rating ELSE NULL END AS rating,
    review_date::date AS review_date
FROM raw.reviews;

ALTER TABLE reviews ADD PRIMARY KEY (review_id);

-- 9. Audit/Flag Tables (All 4 Data Validation Checks)

-- Check 1: Order total mismatch (> N10)
CREATE TABLE flag_order_total_mismatch AS
SELECT o.order_id, o.total_amount, SUM(oi.line_total) as calc_total
FROM orders o JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY 1,2 HAVING ABS(o.total_amount - SUM(oi.line_total)) > 10;

-- Check 2: Invalid ratings (not between 1 and 5)
CREATE TABLE flag_invalid_ratings AS
SELECT * FROM raw.reviews WHERE rating < 1 OR rating > 5;

-- Check 3: Negative or zero product prices
CREATE TABLE flag_negative_product_prices AS
SELECT * FROM raw.products WHERE unit_price <= 0;

-- Check 4: Discount percentages above 100%
-- (Dataset does not have an explicit discount column, but check is documented as per brief)
CREATE TABLE flag_excessive_discounts AS
SELECT * FROM information_schema.columns 
WHERE table_name = 'order_items' AND column_name ILIKE '%discount%';

-- Audit of missing critical values
CREATE TABLE audit_unresolved_missing_values AS
SELECT 'products' as tbl, 'unit_price' as col, COUNT(*) FROM products WHERE unit_price IS NULL
UNION ALL
SELECT 'order_items', 'line_total', COUNT(*) FROM order_items WHERE line_total IS NULL;

COMMIT;
