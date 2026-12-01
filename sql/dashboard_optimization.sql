
-- AI-generated performance optimization.
CREATE MATERIALIZED VIEW IF NOT EXISTS
laurier_internal.fast_order_facts AS
SELECT * FROM laurier_internal.order_facts;

CREATE MATERIALIZED VIEW IF NOT EXISTS
laurier_internal.fast_clean_items AS
SELECT * FROM laurier_internal.clean_items;

CREATE UNIQUE INDEX IF NOT EXISTS fast_orders_idx
ON laurier_internal.fast_order_facts(order_id);

CREATE INDEX IF NOT EXISTS fast_items_idx
ON laurier_internal.fast_clean_items(order_id);

REVOKE ALL ON laurier_internal.fast_order_facts,
laurier_internal.fast_clean_items
FROM PUBLIC, laurier_dashboard;

ANALYZE laurier_internal.fast_order_facts;
ANALYZE laurier_internal.fast_clean_items;
