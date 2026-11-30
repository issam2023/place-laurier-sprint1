-- AI-assisted SQL queries — Sprint 1
-- Raw-data exploration before cleaning

-- Q1: Monthly order volume by channel
SELECT date_trunc('month', order_purchase_ts)::date AS month,
       channel,
       COUNT(DISTINCT order_id) AS orders
FROM laurier_raw.orders
GROUP BY 1, 2
ORDER BY 1, 2;

-- Q2: Customer distribution by region
SELECT region, COUNT(DISTINCT customer_id) AS customers
FROM laurier_raw.customers
GROUP BY region
ORDER BY customers DESC;

-- Q3: Orders without payment records
SELECT COUNT(DISTINCT o.order_id) AS missing_payment
FROM laurier_raw.orders o
WHERE NOT EXISTS (
    SELECT 1 FROM laurier_raw.payments p
    WHERE p.order_id = o.order_id
);

-- Q4: Invalid delivery timestamps
SELECT COUNT(DISTINCT order_id) AS invalid_delivery
FROM laurier_raw.orders
WHERE delivered_ts < shipped_ts;

-- Q5: Payment method distribution
SELECT payment_type,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(AVG(payment_value), 2) AS avg_payment
FROM laurier_raw.payments
GROUP BY payment_type
ORDER BY orders DESC;
