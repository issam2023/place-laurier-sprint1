-- AI-generated aggregate reporting function; review before deployment.
CREATE OR REPLACE FUNCTION laurier_analytics.dashboard_report(dim text, val text)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
WITH x AS (SELECT * FROM laurier_internal.fast_order_facts WHERE
 (dim='All' AND val='All') OR (dim='Region' AND region=val) OR
 (dim='Channel' AND channel=val) OR (dim='Year' AND year::text=val)),
s AS (SELECT * FROM x WHERE is_sale AND order_value IS NOT NULL),
d AS (SELECT * FROM x WHERE is_sale AND delivery_days IS NOT NULL AND estimated_delivery_date IS NOT NULL),
b AS (SELECT customer_id,count(*) n,sum(order_value) gmv FROM s GROUP BY customer_id),
p AS (SELECT DISTINCT r.* FROM laurier_raw.payments r JOIN s USING(order_id)),
pp AS (SELECT DISTINCT ON(order_id) order_id,payment_type FROM p ORDER BY order_id,payment_value DESC NULLS LAST,payment_seq),
a AS (SELECT *,CASE WHEN approval_hours IS NULL THEN 'Unknown' WHEN approval_hours>48 THEN 'Over 48 hours' ELSE '48 hours or less' END approval_group FROM x)
SELECT CASE WHEN (SELECT count(DISTINCT customer_id) FROM x)<10 THEN NULL ELSE jsonb_build_object(
'kpi',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT count(*) valid_sales,sum(order_value) gmv,avg(order_value) aov,(SELECT 100*avg((NOT is_late)::int) FROM d HAVING count(DISTINCT customer_id)>=10) ontime,(SELECT avg(review_score) FROM d WHERE review_score IS NOT NULL HAVING count(DISTINCT customer_id)>=10) review FROM s HAVING count(DISTINCT customer_id)>=10) t),
'monthly',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT month,sum(order_value) gmv,count(*) sales_orders FROM s GROUP BY month HAVING count(DISTINCT customer_id)>=10 ORDER BY month) t),
'region',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT region,sum(order_value) gmv,count(DISTINCT customer_id) active_buyers FROM s GROUP BY region HAVING count(DISTINCT customer_id)>=10) t),
'channel',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT channel,avg(order_value) aov FROM s GROUP BY channel HAVING count(DISTINCT customer_id)>=10) t),
'customer',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT count(*) active_buyers,CASE WHEN count(*) FILTER(WHERE n>1)>=10 AND count(*) FILTER(WHERE n=1)>=10 THEN 100*avg((n>1)::int) END repeat_rate,CASE WHEN count(*) FILTER(WHERE n>1)>=10 AND count(*) FILTER(WHERE n=1)>=10 THEN 100*sum(gmv) FILTER(WHERE n>1)/NULLIF(sum(gmv),0) END repeat_gmv_share FROM b HAVING count(*)>=10) t),
'seller',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT i.seller_id,sum(i.items_value+i.freight_value) gmv FROM laurier_internal.fast_clean_items i JOIN s USING(order_id) GROUP BY i.seller_id HAVING count(DISTINCT s.customer_id)>=10 ORDER BY gmv DESC) t),
'late',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT region,100*avg(is_late::int) late_pct FROM d GROUP BY region HAVING count(DISTINCT customer_id)>=10) t),
'reviews',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT is_late,review_score,count(*) review_count FROM d WHERE review_score IS NOT NULL GROUP BY is_late,review_score HAVING count(DISTINCT customer_id)>=10) t),
'fulfillment',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT region,fulfillment,avg(delivery_days) avg_delivery_days FROM d GROUP BY region,fulfillment HAVING count(DISTINCT customer_id)>=10) t),
'methods',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT payment_type,count(DISTINCT p.order_id) orders,sum(payment_value) payment_value FROM p JOIN s USING(order_id) GROUP BY payment_type HAVING count(DISTINCT customer_id)>=10) t),
'payment',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT (SELECT sum(payment_value) FROM p) recorded_payments,CASE WHEN count(DISTINCT customer_id) FILTER(WHERE pp.order_id IS NULL)>=10 THEN count(*) FILTER(WHERE pp.order_id IS NULL) END missing FROM s LEFT JOIN pp ON pp.order_id=s.order_id HAVING count(DISTINCT customer_id)>=10) t),
'bnpl',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT CASE WHEN payment_type='paiement_en_4' THEN 'BNPL' ELSE 'Other payment' END method,count(*) orders,avg(order_value) aov FROM s JOIN pp USING(order_id) WHERE order_value>=150 AND payment_type IS NOT NULL GROUP BY 1 HAVING count(DISTINCT customer_id)>=10) t),
'risk',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT count(*) FILTER(WHERE NOT is_sale) failed_orders,100*avg((NOT is_sale)::int) failure_rate,sum(order_value) FILTER(WHERE NOT is_sale) value_at_risk FROM x HAVING count(DISTINCT customer_id) FILTER(WHERE NOT is_sale)>=10 AND count(DISTINCT customer_id) FILTER(WHERE is_sale)>=10) t),
'status',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT order_status,count(*) orders FROM x GROUP BY order_status HAVING count(DISTINCT customer_id)>=10) t),
'approval',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT approval_group,100*avg((NOT is_sale)::int) failure_rate FROM a GROUP BY approval_group HAVING count(DISTINCT customer_id)>=10 AND (count(*) FILTER(WHERE NOT is_sale)=0 OR count(DISTINCT customer_id) FILTER(WHERE NOT is_sale)>=10) AND (count(*) FILTER(WHERE is_sale)=0 OR count(DISTINCT customer_id) FILTER(WHERE is_sale)>=10)) t),
'options',(SELECT COALESCE(jsonb_agg(to_jsonb(t)),'[]'::jsonb) FROM (SELECT 'Region' dimension,region value FROM laurier_internal.fast_order_facts GROUP BY region HAVING count(DISTINCT customer_id)>=10 UNION ALL SELECT 'Channel',channel FROM laurier_internal.fast_order_facts GROUP BY channel HAVING count(DISTINCT customer_id)>=10 UNION ALL SELECT 'Year',year::text FROM laurier_internal.fast_order_facts GROUP BY year HAVING count(DISTINCT customer_id)>=10) t)
) END;
$$;
REVOKE ALL ON FUNCTION laurier_analytics.dashboard_report(text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION laurier_analytics.dashboard_report(text,text) TO laurier_dashboard;
