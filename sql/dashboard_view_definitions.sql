-- AI-assisted database architecture documentation

CREATE OR REPLACE VIEW laurier_internal.clean_items AS
 SELECT i.order_id,
    i.seller_id,
    i.quantity,
    ((i.quantity)::numeric *
        CASE
            WHEN (i.unit_price >= (99999)::numeric) THEN p.list_price
            ELSE i.unit_price
        END) AS items_value,
    abs(i.freight_value) AS freight_value
   FROM (( SELECT DISTINCT order_items.order_id,
            order_items.item_seq,
            order_items.product_id,
            order_items.seller_id,
            order_items.quantity,
            order_items.unit_price,
            order_items.freight_value
           FROM laurier_raw.order_items
          WHERE (order_items.quantity > 0)) i
     LEFT JOIN laurier_raw.products p ON ((i.product_id = p.product_id)));

CREATE OR REPLACE VIEW laurier_internal.order_facts AS
 WITH orders_clean AS (
         SELECT DISTINCT orders.order_id,
            orders.customer_id,
            orders.order_status,
            orders.channel,
            orders.fulfillment,
            orders.order_purchase_ts,
            orders.order_approved_ts,
            orders.shipped_ts,
            orders.delivered_ts,
            orders.estimated_delivery_date,
            orders.promo_code
           FROM laurier_raw.orders
        ), order_values AS (
         SELECT clean_items.order_id,
            (sum(clean_items.items_value) + sum(clean_items.freight_value)) AS order_value
           FROM laurier_internal.clean_items
          GROUP BY clean_items.order_id
        ), latest_reviews AS (
         SELECT DISTINCT ON (reviews.order_id) reviews.order_id,
            reviews.review_score
           FROM laurier_raw.reviews
          WHERE (reviews.review_score IS NOT NULL)
          ORDER BY reviews.order_id, reviews.review_ts DESC NULLS LAST, reviews.review_id
        ), facts AS (
         SELECT o.order_id,
            o.customer_id,
            c.region,
            o.channel,
            o.fulfillment,
            o.order_status,
            o.order_purchase_ts,
            o.order_approved_ts,
            o.estimated_delivery_date,
                CASE
                    WHEN (o.delivered_ts < o.shipped_ts) THEN NULL::timestamp without time zone
                    ELSE o.delivered_ts
                END AS delivered_ts,
            v.order_value,
            r.review_score,
            (o.order_status <> ALL (ARRAY['canceled'::text, 'unavailable'::text])) AS is_sale
           FROM (((orders_clean o
             JOIN laurier_raw.customers c USING (customer_id))
             LEFT JOIN order_values v USING (order_id))
             LEFT JOIN latest_reviews r USING (order_id))
        )
 SELECT order_id,
    customer_id,
    region,
    channel,
    fulfillment,
    order_status,
    order_purchase_ts,
    order_approved_ts,
    estimated_delivery_date,
    delivered_ts,
    order_value,
    review_score,
    is_sale,
    (EXTRACT(year FROM order_purchase_ts))::integer AS year,
    (date_trunc('month'::text, order_purchase_ts))::date AS month,
    (EXTRACT(epoch FROM (delivered_ts - order_purchase_ts)) / (86400)::numeric) AS delivery_days,
    ((delivered_ts)::date > estimated_delivery_date) AS is_late,
    (EXTRACT(epoch FROM (order_approved_ts - order_purchase_ts)) / (3600)::numeric) AS approval_hours
   FROM facts;

CREATE OR REPLACE VIEW laurier_analytics.approval_risk AS
 SELECT
        CASE
            WHEN (approval_hours IS NULL) THEN 'Unknown'::text
            WHEN (approval_hours > (48)::numeric) THEN 'Over 48 hours'::text
            ELSE '48 hours or less'::text
        END AS approval_group,
    count(*) AS orders,
    round(((100)::numeric * avg(((NOT is_sale))::integer)), 2) AS failure_rate
   FROM laurier_internal.order_facts
  GROUP BY
        CASE
            WHEN (approval_hours IS NULL) THEN 'Unknown'::text
            WHEN (approval_hours > (48)::numeric) THEN 'Over 48 hours'::text
            ELSE '48 hours or less'::text
        END
 HAVING (count(DISTINCT customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.bnpl_comparison AS
 WITH primary_payment AS (
         SELECT DISTINCT ON (payments.order_id) payments.order_id,
            payments.payment_type
           FROM laurier_raw.payments
          ORDER BY payments.order_id, payments.payment_value DESC NULLS LAST, payments.payment_seq
        )
 SELECT
        CASE
            WHEN (p.payment_type = 'paiement_en_4'::text) THEN 'BNPL'::text
            ELSE 'Other payment'::text
        END AS payment_group,
    count(*) AS orders,
    round(avg(f.order_value), 2) AS aov
   FROM (laurier_internal.order_facts f
     JOIN primary_payment p USING (order_id))
  WHERE (f.is_sale AND (f.order_value >= (150)::numeric) AND (p.payment_type IS NOT NULL))
  GROUP BY
        CASE
            WHEN (p.payment_type = 'paiement_en_4'::text) THEN 'BNPL'::text
            ELSE 'Other payment'::text
        END
 HAVING (count(DISTINCT f.customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.channel_sales AS
 SELECT channel,
    count(*) AS sales_orders,
    round(sum(order_value), 2) AS gmv,
    round(avg(order_value), 2) AS aov
   FROM laurier_internal.order_facts
  WHERE (is_sale AND (order_value IS NOT NULL))
  GROUP BY channel
 HAVING (count(DISTINCT customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.customer_kpis AS
 WITH buyers AS (
         SELECT order_facts.customer_id,
            count(*) AS orders,
            sum(order_facts.order_value) AS gmv
           FROM laurier_internal.order_facts
          WHERE (order_facts.is_sale AND (order_facts.order_value IS NOT NULL))
          GROUP BY order_facts.customer_id
        )
 SELECT count(*) AS active_buyers,
    round(((100)::numeric * avg(((orders > 1))::integer)), 2) AS repeat_rate,
    round((((100)::numeric * sum(gmv) FILTER (WHERE (orders > 1))) / NULLIF(sum(gmv), (0)::numeric)), 2) AS repeat_gmv_share
   FROM buyers
 HAVING (count(*) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.executive_kpis AS
 SELECT count(*) AS total_orders,
    count(*) FILTER (WHERE (is_sale AND (order_value IS NOT NULL))) AS valid_sales,
    round(sum(order_value) FILTER (WHERE is_sale), 2) AS gmv,
    round(avg(order_value) FILTER (WHERE is_sale), 2) AS aov,
    round(((100)::numeric * avg(((NOT is_late))::integer) FILTER (WHERE (is_sale AND (delivery_days IS NOT NULL)))), 2) AS ontime_pct,
    round(avg(review_score) FILTER (WHERE (is_sale AND (delivery_days IS NOT NULL) AND (estimated_delivery_date IS NOT NULL))), 2) AS average_review
   FROM laurier_internal.order_facts
 HAVING (count(DISTINCT customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.fulfillment_performance AS
 SELECT region,
    fulfillment,
    count(*) AS delivered_orders,
    round(avg(delivery_days), 2) AS avg_delivery_days
   FROM laurier_internal.order_facts
  WHERE (is_sale AND (delivery_days IS NOT NULL) AND (estimated_delivery_date IS NOT NULL))
  GROUP BY region, fulfillment
 HAVING (count(DISTINCT customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.monthly_sales AS
 WITH orders_clean AS (
         SELECT DISTINCT orders.order_id,
            orders.customer_id,
            orders.order_status,
            orders.channel,
            orders.fulfillment,
            orders.order_purchase_ts,
            orders.order_approved_ts,
            orders.shipped_ts,
            orders.delivered_ts,
            orders.estimated_delivery_date,
            orders.promo_code
           FROM laurier_raw.orders
        ), items_clean AS (
         SELECT DISTINCT order_items.order_id,
            order_items.item_seq,
            order_items.product_id,
            order_items.seller_id,
            order_items.quantity,
            order_items.unit_price,
            order_items.freight_value
           FROM laurier_raw.order_items
          WHERE (order_items.quantity > 0)
        ), order_values AS (
         SELECT i.order_id,
            sum((((i.quantity)::numeric *
                CASE
                    WHEN (i.unit_price >= (99999)::numeric) THEN p.list_price
                    ELSE i.unit_price
                END) + abs(i.freight_value))) AS order_value
           FROM (items_clean i
             LEFT JOIN laurier_raw.products p ON ((i.product_id = p.product_id)))
          GROUP BY i.order_id
        )
 SELECT (date_trunc('month'::text, o.order_purchase_ts))::date AS month,
    count(*) AS sales_orders,
    round(sum(v.order_value), 2) AS gmv,
    round(avg(v.order_value), 2) AS aov
   FROM (orders_clean o
     JOIN order_values v ON ((o.order_id = v.order_id)))
  WHERE ((o.order_status <> ALL (ARRAY['canceled'::text, 'unavailable'::text])) AND (v.order_value IS NOT NULL))
  GROUP BY ((date_trunc('month'::text, o.order_purchase_ts))::date)
 HAVING (count(DISTINCT o.customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.order_status AS
 SELECT order_status,
    count(*) AS orders
   FROM laurier_internal.order_facts
  GROUP BY order_status
 HAVING (count(DISTINCT customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.payment_kpis AS
 WITH payments AS (
         SELECT DISTINCT payments.order_id,
            payments.payment_seq,
            payments.payment_type,
            payments.installments,
            payments.payment_value
           FROM laurier_raw.payments
        ), payment_totals AS (
         SELECT payments.order_id,
            sum(payments.payment_value) AS amount
           FROM payments
          GROUP BY payments.order_id
        )
 SELECT round(sum(p.amount), 2) AS recorded_payments,
    count(*) FILTER (WHERE (p.order_id IS NULL)) AS orders_without_payment
   FROM (laurier_internal.order_facts f
     LEFT JOIN payment_totals p USING (order_id))
  WHERE (f.is_sale AND (f.order_value IS NOT NULL))
 HAVING (count(DISTINCT f.customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.payment_methods AS
 WITH payments AS (
         SELECT DISTINCT payments.order_id,
            payments.payment_seq,
            payments.payment_type,
            payments.installments,
            payments.payment_value
           FROM laurier_raw.payments
        )
 SELECT p.payment_type,
    count(DISTINCT f.order_id) AS orders,
    round(sum(p.payment_value), 2) AS payment_value
   FROM (payments p
     JOIN laurier_internal.order_facts f USING (order_id))
  WHERE (f.is_sale AND (f.order_value IS NOT NULL))
  GROUP BY p.payment_type
 HAVING (count(DISTINCT f.customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.regional_delivery AS
 SELECT region,
    count(*) AS delivered_orders,
    round(((100)::numeric * avg((is_late)::integer)), 2) AS late_pct,
    round(avg(delivery_days), 2) AS avg_delivery_days
   FROM laurier_internal.order_facts
  WHERE (is_sale AND (delivery_days IS NOT NULL) AND (estimated_delivery_date IS NOT NULL))
  GROUP BY region
 HAVING (count(DISTINCT customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.regional_sales AS
 SELECT region,
    count(*) AS sales_orders,
    count(DISTINCT customer_id) AS active_buyers,
    round(sum(order_value), 2) AS gmv,
    round(avg(order_value), 2) AS aov
   FROM laurier_internal.order_facts
  WHERE (is_sale AND (order_value IS NOT NULL))
  GROUP BY region
 HAVING (count(DISTINCT customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.review_distribution AS
 SELECT is_late,
    review_score,
    count(*) AS review_count
   FROM laurier_internal.order_facts
  WHERE (is_sale AND (delivery_days IS NOT NULL) AND (estimated_delivery_date IS NOT NULL) AND (review_score IS NOT NULL))
  GROUP BY is_late, review_score
 HAVING (count(DISTINCT customer_id) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.risk_kpis AS
 SELECT count(*) FILTER (WHERE (NOT is_sale)) AS failed_orders,
    round(((100)::numeric * avg(((NOT is_sale))::integer)), 2) AS failure_rate,
    round(sum(order_value) FILTER (WHERE (NOT is_sale)), 2) AS value_at_risk
   FROM laurier_internal.order_facts
 HAVING (count(DISTINCT customer_id) FILTER (WHERE (NOT is_sale)) >= 10);

CREATE OR REPLACE VIEW laurier_analytics.seller_performance AS
 SELECT i.seller_id,
    count(DISTINCT f.order_id) AS sales_orders,
    round(sum((i.items_value + i.freight_value)), 2) AS gmv
   FROM (laurier_internal.clean_items i
     JOIN laurier_internal.order_facts f USING (order_id))
  WHERE (f.is_sale AND (f.order_value IS NOT NULL))
  GROUP BY i.seller_id
 HAVING (count(DISTINCT f.customer_id) >= 10);

