-- =========================================================
-- PROJECT 02: SQL BUSINESS INTELLIGENCE & REVENUE ANALYTICS
-- Database: PostgreSQL
-- Dataset: Synthetic retail transactions
-- Run this file first.
-- =========================================================

CREATE SCHEMA IF NOT EXISTS retail_analytics;
SET search_path TO retail_analytics;

-- 1. RELATIONAL DATABASE DESIGN
CREATE TABLE IF NOT EXISTS customers (
    customer_id INT PRIMARY KEY,
    customer_segment VARCHAR(30) NOT NULL,
    signup_date DATE NOT NULL
);

CREATE TABLE IF NOT EXISTS products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    list_price NUMERIC(10,2) NOT NULL CHECK (list_price >= 0),
    unit_cost NUMERIC(10,2) NOT NULL CHECK (unit_cost >= 0)
);

CREATE TABLE IF NOT EXISTS sales_orders (
    order_id INT PRIMARY KEY,
    order_date DATE NOT NULL,
    customer_id INT NOT NULL REFERENCES customers(customer_id),
    region VARCHAR(50) NOT NULL,
    sales_channel VARCHAR(30) NOT NULL
);

CREATE TABLE IF NOT EXISTS order_items (
    order_item_id INT PRIMARY KEY,
    order_id INT NOT NULL REFERENCES sales_orders(order_id),
    product_id INT NOT NULL REFERENCES products(product_id),
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0),
    unit_cost NUMERIC(10,2) NOT NULL CHECK (unit_cost >= 0),
    discount_rate NUMERIC(5,2) NOT NULL CHECK (discount_rate BETWEEN 0 AND 1)
);

-- 2. SYNTHETIC REFERENCE DATA
INSERT INTO products
    (product_id, product_name, category, list_price, unit_cost)
VALUES
    (1, 'Laptop', 'Electronics', 1200, 850),
    (2, 'Smartphone', 'Electronics', 800, 550),
    (3, 'Headphones', 'Accessories', 150, 70),
    (4, 'Office Chair', 'Furniture', 250, 140),
    (5, 'Desk', 'Furniture', 400, 240),
    (6, 'Monitor', 'Electronics', 350, 220),
    (7, 'Keyboard', 'Accessories', 80, 35),
    (8, 'Mouse', 'Accessories', 45, 18)
ON CONFLICT (product_id) DO NOTHING;

INSERT INTO customers (customer_id, customer_segment, signup_date)
SELECT
    n,
    CASE
        WHEN n % 3 = 0 THEN 'Premium'
        WHEN n % 3 = 1 THEN 'Standard'
        ELSE 'Basic'
    END,
    DATE '2024-01-01' + (n % 365)
FROM generate_series(1, 100) AS s(n)
ON CONFLICT (customer_id) DO NOTHING;

-- 500 orders distributed across 100 customers.
-- The distribution intentionally creates repeat purchasers.
INSERT INTO sales_orders
    (order_id, order_date, customer_id, region, sales_channel)
SELECT
    n,
    DATE '2025-01-01' + ((n * 7) % 365),
    CASE
        WHEN n <= 100 THEN n
        WHEN n <= 350 THEN ((n - 101) % 40) + 1
        WHEN n <= 410 THEN n - 310
        ELSE ((n - 411) % 40) + 1
    END,
    CASE
        WHEN n % 5 = 0 THEN 'Helsinki'
        WHEN n % 5 = 1 THEN 'Lappeenranta'
        WHEN n % 5 = 2 THEN 'Tampere'
        WHEN n % 5 = 3 THEN 'Turku'
        ELSE 'Oulu'
    END,
    CASE
        WHEN n % 3 = 0 THEN 'Online'
        WHEN n % 3 = 1 THEN 'Retail'
        ELSE 'Wholesale'
    END
FROM generate_series(1, 500) AS s(n)
ON CONFLICT (order_id) DO NOTHING;

-- Two line items per order: 1,000 order-item records.
INSERT INTO order_items
    (order_item_id, order_id, product_id, quantity,
     unit_price, unit_cost, discount_rate)
SELECT
    (o.order_id * 2) + line.line_no,
    o.order_id,
    p.product_id,
    1 + ((o.order_id + line.line_no) % 5),
    p.list_price,
    p.unit_cost,
    ((o.order_id + line.line_no) % 16)::NUMERIC / 100
FROM sales_orders AS o
CROSS JOIN generate_series(1, 2) AS line(line_no)
JOIN products AS p
    ON p.product_id = ((o.order_id * 3 + line.line_no * 2) % 8) + 1
ON CONFLICT (order_item_id) DO NOTHING;

-- 3. QUICK ROW-COUNT VALIDATION
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'sales_orders', COUNT(*) FROM sales_orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items;
