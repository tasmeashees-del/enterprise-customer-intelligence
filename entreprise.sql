SELECT current_database();
CREATE TABLE customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix INTEGER,
    customer_city VARCHAR(100),
    customer_state VARCHAR(10)
);

CREATE TABLE sellers (
    seller_id VARCHAR(50) PRIMARY KEY,
    seller_zip_code_prefix INTEGER,
    seller_city VARCHAR(100),
    seller_state VARCHAR(10)
);

CREATE TABLE products (
    product_id VARCHAR(50) PRIMARY KEY,
    product_category_name VARCHAR(150),
    product_name_lenght INTEGER,
    product_description_lenght INTEGER,
    product_photos_qty INTEGER,
    product_weight_g NUMERIC,
    product_length_cm NUMERIC,
    product_height_cm NUMERIC,
    product_width_cm NUMERIC
);
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;
CREATE TABLE orders (
    order_id VARCHAR(50) PRIMARY KEY,
    customer_id VARCHAR(50),
    order_status VARCHAR(30),
    order_purchase_timestamp TIMESTAMP,
    order_approved_at TIMESTAMP,
    order_delivered_carrier_date TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

CREATE TABLE order_items (
    order_id VARCHAR(50),
    order_item_id INTEGER,
    product_id VARCHAR(50),
    seller_id VARCHAR(50),
    shipping_limit_date TIMESTAMP,
    price NUMERIC(12,2),
    freight_value NUMERIC(12,2)
);

CREATE TABLE payments (
    order_id VARCHAR(50),
    payment_sequential INTEGER,
    payment_type VARCHAR(50),
    payment_installments INTEGER,
    payment_value NUMERIC(12,2)
);

CREATE TABLE customer_rfm (
    customer_unique_id VARCHAR(50),
    recency INTEGER,
    frequency INTEGER,
    monetary NUMERIC(14,2),
    r_score INTEGER,
    f_score INTEGER,
    m_score INTEGER,
    customer_segment VARCHAR(50)
);

CREATE TABLE seller_analysis (
    seller_id VARCHAR(50),
    total_orders INTEGER,
    total_items INTEGER,
    product_revenue NUMERIC(14,2),
    average_item_price NUMERIC(12,2),
    seller_city VARCHAR(100),
    seller_state VARCHAR(10)
);

CREATE TABLE delivery_analysis (
    order_id VARCHAR(50),
    customer_id VARCHAR(50),
    order_status VARCHAR(30),
    order_purchase_timestamp TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP,
    order_value NUMERIC(14,2),
    delivery_days INTEGER,
    delay_days INTEGER,
    delivery_status VARCHAR(30)
);
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;

SELECT COUNT(*) AS total_customers
FROM customers;
SELECT *
FROM customers
LIMIT 10;
SELECT COUNT(*) FROM sellers;
SELECT COUNT(*) FROM products;
SELECT COUNT(*) FROM seller_analysis;
SELECT COUNT(*) FROM payments;
SELECT COUNT(*) FROM orders;
SELECT COUNT(*) FROM order_reviews;
SELECT COUNT(*) FROM order_items;
SELECT COUNT(*) FROM category translation;
SELECT COUNT(*) FROM sellers;SELECT COUNT(*) FROM seller
--How many unique customers have placed orders?
SELECT
    COUNT(DISTINCT c.customer_unique_id) AS total_unique_customers
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id;
--Who are our most valuable customers?
SELECT
    c.customer_unique_id,
    SUM(oi.price + oi.freight_value) AS total_revenue
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY c.customer_unique_id
ORDER BY total_revenue DESC
LIMIT 10;
--How frequently do customers purchase?
SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_unique_id
ORDER BY total_orders DESC
LIMIT 20;
--Which customers are likely to stop purchasing?
WITH customer_last_purchase AS (
    SELECT
        c.customer_unique_id,
        MAX(o.order_purchase_timestamp) AS last_purchase
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),
dataset_date AS (
    SELECT MAX(order_purchase_timestamp) AS max_date
    FROM orders
)
SELECT
    customer_unique_id,
    last_purchase,
    max_date::date - last_purchase::date AS inactive_days
FROM customer_last_purchase
CROSS JOIN dataset_date
WHERE max_date - last_purchase > INTERVAL '180 days'
ORDER BY inactive_days DESC;
--Which customer segments generate the highest revenue?
SELECT
    customer_segment,
    COUNT(*) AS total_customers,
    SUM(monetary) AS total_revenue,
    AVG(monetary) AS average_customer_value
FROM customer_rfm
GROUP BY customer_segment
ORDER BY total_revenue DESC;
-- What is the total sales revenue?
SELECT
    ROUND(SUM(price + freight_value), 2) AS total_sales_revenue
FROM order_items;
--What is the total sales revenue?
SELECT
    ROUND(SUM(price + freight_value), 2) AS total_sales_revenue
FROM order_items;
-- Which months have the highest sales?
SELECT
    TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM') AS sales_month,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS monthly_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY sales_month
ORDER BY monthly_revenue DESC;
--What are the yearly sales trends?
SELECT
    EXTRACT(YEAR FROM o.order_purchase_timestamp) AS sales_year,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS yearly_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY sales_year
ORDER BY sales_year;
--What is the average order value (AOV)?
WITH order_revenue AS (
    SELECT
        order_id,
        SUM(price + freight_value) AS revenue
    FROM order_items
    GROUP BY order_id
)
SELECT
    ROUND(AVG(revenue), 2) AS average_order_value
FROM order_revenue;
--Which products generate the most revenue?
SELECT
    p.product_id,
    p.product_category_name,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS product_revenue
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_category_name
ORDER BY product_revenue DESC
LIMIT 10;
--Which product categories are most popular?
SELECT
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name
    ) AS category,
    COUNT(*) AS total_items_sold
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct
    ON p.product_category_name = ct.product_category_name
GROUP BY category
ORDER BY total_items_sold DESC
LIMIT 10;
--Which categories generate the highest revenue?
SELECT
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name
    ) AS category,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS category_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct
    ON p.product_category_name = ct.product_category_name
GROUP BY category
ORDER BY category_revenue DESC
LIMIT 10;
--Which products have the highest demand?
SELECT
    product_id,
    COUNT(*) AS units_sold
FROM order_items
GROUP BY product_id
ORDER BY units_sold DESC
LIMIT 10;
--Who are the top-performing sellers?
SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS total_revenue
FROM sellers s
JOIN order_items oi ON s.seller_id = oi.seller_id
GROUP BY s.seller_id, s.seller_city, s.seller_state
ORDER BY total_revenue DESC
LIMIT 10;
-- Which sellers generate the highest revenue?
SELECT
    seller_id,
    ROUND(SUM(price + freight_value), 2) AS seller_revenue
FROM order_items
GROUP BY seller_id
ORDER BY seller_revenue DESC
LIMIT 10;
--Which sellers have the most orders?
 SELECT
    s.seller_id,
    s.seller_city,
    COUNT(DISTINCT oi.order_id) AS total_orders
FROM sellers s
JOIN order_items oi ON s.seller_id = oi.seller_id
GROUP BY s.seller_id, s.seller_city
ORDER BY total_orders
desc limit 10;
-- What percentage of orders are delivered late?
SELECT
    COUNT(*) FILTER (
        WHERE order_delivered_customer_date >
              order_estimated_delivery_date
    ) AS late_orders,

    COUNT(*) AS delivered_orders,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE order_delivered_customer_date >
                  order_estimated_delivery_date
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS late_delivery_percentage
FROM orders
WHERE order_status = 'delivered';
--What is the average delivery time?
SELECT
    ROUND(
        AVG(
            EXTRACT(
                EPOCH FROM (
                    order_delivered_customer_date -
                    order_purchase_timestamp
                )
            ) / 86400
        )::numeric,
        2
    ) AS average_delivery_days
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;
--Does late delivery affect customer review scores?
SELECT
    CASE
        WHEN o.order_delivered_customer_date >
             o.order_estimated_delivery_date
        THEN 'Late Delivery'
        ELSE 'On-Time Delivery'
    END AS delivery_category,

    COUNT(r.review_id) AS total_reviews,
    ROUND(AVG(r.review_score), 2) AS average_review_score

FROM orders o
JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY delivery_category;
--Which payment methods are most popular?
SELECT
    payment_type,
    COUNT(*) AS payment_transactions,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value
FROM payments
GROUP BY payment_type
ORDER BY total_orders DESC;