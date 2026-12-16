-- =========================================================
-- PROJECT 02: BUSINESS ANALYSIS & ADVANCED SQL
-- Run after 01_setup_and_generate_data.sql.
-- =========================================================

SET search_path TO retail_analytics;

-- 1. DATA QUALITY CHECKS

-- Missing values in key order fields
SELECT
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS missing_customer_ids,
    COUNT(*) FILTER (WHERE order_date IS NULL) AS missing_order_dates
FROM sales_orders;

-- Invalid quantities, prices, costs or discount rates
SELECT *
FROM order_items
WHERE quantity <= 0
   OR unit_price < 0
   OR unit_cost < 0
   OR discount_rate NOT BETWEEN 0 AND 1;

-- Duplicate order IDs (the primary key should prevent these)
SELECT order_id, COUNT(*) AS duplicate_count
FROM sales_orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- Referential-integrity check for product references
SELECT oi.*
FROM order_items AS oi
LEFT JOIN products AS p ON oi.product_id = p.product_id
WHERE p.product_id IS NULL;

-- 2. OVERALL BUSINESS PERFORMANCE
SELECT
    COUNT(DISTINCT so.order_id) AS total_orders,
    SUM(oi.quantity) AS units_sold,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_rate)), 2)
        AS total_revenue,
    ROUND(SUM(oi.quantity *
        (oi.unit_price * (1 - oi.discount_rate) - oi.unit_cost)), 2)
        AS total_profit,
    ROUND(
        100.0 * SUM(oi.quantity *
            (oi.unit_price * (1 - oi.discount_rate) - oi.unit_cost))
        / NULLIF(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_rate)), 0),
        2
    ) AS profit_margin_percentage
FROM sales_orders AS so
JOIN order_items AS oi ON so.order_id = oi.order_id;

-- 3. PRODUCT REVENUE AND PROFITABILITY
SELECT
    p.product_name,
    p.category,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_rate)), 2)
        AS revenue,
    ROUND(SUM(oi.quantity *
        (oi.unit_price * (1 - oi.discount_rate) - oi.unit_cost)), 2)
        AS profit
FROM products AS p
JOIN order_items AS oi ON p.product_id = oi.product_id
GROUP BY p.product_name, p.category
ORDER BY profit DESC;

-- 4. REGIONAL PERFORMANCE
SELECT
    so.region,
    COUNT(DISTINCT so.order_id) AS total_orders,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_rate)), 2)
        AS revenue,
    ROUND(SUM(oi.quantity *
        (oi.unit_price * (1 - oi.discount_rate) - oi.unit_cost)), 2)
        AS profit
FROM sales_orders AS so
JOIN order_items AS oi ON so.order_id = oi.order_id
GROUP BY so.region
ORDER BY revenue DESC;

-- 5. SALES CHANNEL PERFORMANCE
SELECT
    so.sales_channel,
    COUNT(DISTINCT so.order_id) AS total_orders,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_rate)), 2)
        AS revenue
FROM sales_orders AS so
JOIN order_items AS oi ON so.order_id = oi.order_id
GROUP BY so.sales_channel
ORDER BY revenue DESC;

-- 6. MONTHLY REVENUE
SELECT
    DATE_TRUNC('month', so.order_date)::DATE AS sales_month,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_rate)), 2)
        AS monthly_revenue
FROM sales_orders AS so
JOIN order_items AS oi ON so.order_id = oi.order_id
GROUP BY DATE_TRUNC('month', so.order_date)
ORDER BY sales_month;

-- 7. MONTH-OVER-MONTH REVENUE GROWTH (CTE + LAG)
WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', so.order_date)::DATE AS sales_month,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount_rate)) AS revenue
    FROM sales_orders AS so
    JOIN order_items AS oi ON so.order_id = oi.order_id
    GROUP BY DATE_TRUNC('month', so.order_date)
),
revenue_comparison AS (
    SELECT
        sales_month,
        revenue,
        LAG(revenue) OVER (ORDER BY sales_month) AS previous_month_revenue
    FROM monthly_revenue
)
SELECT
    sales_month,
    ROUND(revenue, 2) AS revenue,
    ROUND(previous_month_revenue, 2) AS previous_month_revenue,
    ROUND(
        100.0 * (revenue - previous_month_revenue)
        / NULLIF(previous_month_revenue, 0), 2
    ) AS growth_percentage
FROM revenue_comparison
ORDER BY sales_month;

-- 8. TOP THREE PRODUCTS IN EACH CATEGORY (DENSE_RANK)
WITH product_profit AS (
    SELECT
        p.category,
        p.product_name,
        SUM(oi.quantity *
            (oi.unit_price * (1 - oi.discount_rate) - oi.unit_cost))
            AS total_profit
    FROM products AS p
    JOIN order_items AS oi ON p.product_id = oi.product_id
    GROUP BY p.category, p.product_name
),
ranked_products AS (
    SELECT
        *,
        DENSE_RANK() OVER (
            PARTITION BY category ORDER BY total_profit DESC
        ) AS product_rank
    FROM product_profit
)
SELECT
    category,
    product_name,
    ROUND(total_profit, 2) AS total_profit,
    product_rank
FROM ranked_products
WHERE product_rank <= 3
ORDER BY category, product_rank;

-- 9. TOP TEN CUSTOMERS BY REVENUE
SELECT
    c.customer_id,
    c.customer_segment,
    COUNT(DISTINCT so.order_id) AS total_orders,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_rate)), 2)
        AS customer_lifetime_revenue
FROM customers AS c
JOIN sales_orders AS so ON c.customer_id = so.customer_id
JOIN order_items AS oi ON so.order_id = oi.order_id
GROUP BY c.customer_id, c.customer_segment
ORDER BY customer_lifetime_revenue DESC
LIMIT 10;

-- 10. REPEAT CUSTOMER RATE
WITH customer_orders AS (
    SELECT customer_id, COUNT(*) AS order_count
    FROM sales_orders
    GROUP BY customer_id
)
SELECT
    COUNT(*) AS total_customers_with_orders,
    COUNT(*) FILTER (WHERE order_count > 1) AS repeat_customers,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE order_count > 1)
        / NULLIF(COUNT(*), 0), 2
    ) AS repeat_customer_percentage
FROM customer_orders;

-- 11. RUNNING REVENUE TOTAL
WITH daily_revenue AS (
    SELECT
        so.order_date,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount_rate)) AS revenue
    FROM sales_orders AS so
    JOIN order_items AS oi ON so.order_id = oi.order_id
    GROUP BY so.order_date
)
SELECT
    order_date,
    ROUND(revenue, 2) AS daily_revenue,
    ROUND(
        SUM(revenue) OVER (
            ORDER BY order_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ), 2
    ) AS cumulative_revenue
FROM daily_revenue
ORDER BY order_date;

-- 12. REUSABLE BUSINESS INTELLIGENCE VIEW
CREATE OR REPLACE VIEW monthly_business_performance AS
SELECT
    DATE_TRUNC('month', so.order_date)::DATE AS sales_month,
    so.region,
    so.sales_channel,
    COUNT(DISTINCT so.order_id) AS total_orders,
    SUM(oi.quantity) AS units_sold,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_rate)), 2)
        AS revenue,
    ROUND(SUM(oi.quantity *
        (oi.unit_price * (1 - oi.discount_rate) - oi.unit_cost)), 2)
        AS profit
FROM sales_orders AS so
JOIN order_items AS oi ON so.order_id = oi.order_id
GROUP BY
    DATE_TRUNC('month', so.order_date),
    so.region,
    so.sales_channel;

-- Preview the final analytical view
SELECT *
FROM monthly_business_performance
ORDER BY sales_month, region, sales_channel;
