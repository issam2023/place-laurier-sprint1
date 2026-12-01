-- AI-assisted SQL aggregation layer

CREATE OR REPLACE VIEW laurier_analytics.seller_performance AS
SELECT
    i.seller_id,
    COUNT(DISTINCT f.order_id) AS sales_orders,
    ROUND(SUM(i.items_value + i.freight_value), 2) AS gmv
FROM laurier_internal.clean_items i
JOIN laurier_internal.order_facts f USING (order_id)
WHERE f.is_sale AND f.order_value IS NOT NULL
GROUP BY i.seller_id
HAVING COUNT(DISTINCT f.customer_id) >= 10;

CREATE OR REPLACE VIEW laurier_analytics.payment_methods AS
WITH payments AS (
    SELECT DISTINCT *
    FROM laurier_raw.payments
)
SELECT
    p.payment_type,
    COUNT(DISTINCT f.order_id) AS orders,
    ROUND(SUM(p.payment_value), 2) AS payment_value
FROM payments p
JOIN laurier_internal.order_facts f USING (order_id)
WHERE f.is_sale AND f.order_value IS NOT NULL
GROUP BY p.payment_type
HAVING COUNT(DISTINCT f.customer_id) >= 10;

CREATE OR REPLACE VIEW laurier_analytics.payment_kpis AS
WITH payments AS (
    SELECT DISTINCT *
    FROM laurier_raw.payments
),
payment_totals AS (
    SELECT order_id, SUM(payment_value) AS amount
    FROM payments
    GROUP BY order_id
)
SELECT
    ROUND(SUM(p.amount), 2) AS recorded_payments,
    COUNT(*) FILTER (
        WHERE p.order_id IS NULL
    ) AS orders_without_payment
FROM laurier_internal.order_facts f
LEFT JOIN payment_totals p USING (order_id)
WHERE f.is_sale AND f.order_value IS NOT NULL
HAVING COUNT(DISTINCT f.customer_id) >= 10;

CREATE OR REPLACE VIEW laurier_analytics.bnpl_comparison AS
WITH primary_payment AS (
    SELECT DISTINCT ON (order_id)
        order_id, payment_type
    FROM laurier_raw.payments
    ORDER BY order_id,
             payment_value DESC NULLS LAST,
             payment_seq
)
SELECT
    CASE
        WHEN p.payment_type = 'paiement_en_4'
        THEN 'BNPL'
        ELSE 'Other payment'
    END AS payment_group,
    COUNT(*) AS orders,
    ROUND(AVG(f.order_value), 2) AS aov
FROM laurier_internal.order_facts f
JOIN primary_payment p USING (order_id)
WHERE f.is_sale
  AND f.order_value >= 150
  AND p.payment_type IS NOT NULL
GROUP BY 1
HAVING COUNT(DISTINCT f.customer_id) >= 10;

REVOKE ALL ON ALL TABLES
IN SCHEMA laurier_analytics FROM PUBLIC;
