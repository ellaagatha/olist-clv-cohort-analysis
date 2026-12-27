-- 01_data_cleaning_and_modeling.sql
-- Purpose: Clean, deduplicate, and join 6 raw Olist relational tables into a
--          single order-level fact table (fact_clean_orders) for Cohort & RFM
--          financial modeling.

-- Step 1: Drop existing target tables/views to ensure idempotent script execution
DROP TABLE IF EXISTS fact_clean_orders;
DROP TABLE IF EXISTS master_clean_orders;

-- Step 2: Build the master order-level fact table using pre-aggregated CTEs
--         to prevent Cartesian fan-out across multi-item and installment orders
CREATE TABLE fact_clean_orders AS
WITH agg_payments AS (
    -- Pre-aggregate total payment value per order_id (handles split/installment payments)
    SELECT 
        order_id,
        SUM(payment_value) AS revenue
    FROM olist_order_payments_dataset
    GROUP BY order_id
),
agg_items AS (
    -- Deduplicate multi-item orders to 1 primary English product category per order_id
    -- and impute missing category labels as 'uncategorized'
    SELECT 
        oi.order_id,
        MAX(COALESCE(pct.product_category_name_english, p.product_category_name, 'uncategorized')) AS product_category_english
    FROM olist_order_items_dataset oi
    LEFT JOIN olist_products_dataset p 
        ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation pct 
        ON p.product_category_name = pct.product_category_name
    GROUP BY oi.order_id
)
-- Step 3: Join cleaned customer, payment, and product attributes at 1-to-1 order granularity
SELECT 
    o.order_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_purchase_timestamp,
    -- Feature engineering: extract acquisition/transaction month formats for Cohort indexing
    STRFTIME('%Y-%m-01', o.order_purchase_timestamp) AS order_month_date,
    STRFTIME('%Y-%m', o.order_purchase_timestamp) AS order_month,
    ai.product_category_english,
    ap.revenue,
    ap.revenue AS net_revenue
FROM olist_orders_dataset o
INNER JOIN olist_customers_dataset c 
    ON o.customer_id = c.customer_id
INNER JOIN agg_payments ap 
    ON o.order_id = ap.order_id
INNER JOIN agg_items ai 
    ON o.order_id = ai.order_id
    
-- Step 4: Apply business rules: keep only completed ('delivered') orders with positive
--         revenue and trim the incomplete final month (<= 2018-08-31)
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp <= '2018-08-31 23:59:59'
  AND ap.revenue > 0;

-- Step 5: Create a compatibility view alias for downstream Python notebook queries
CREATE VIEW master_clean_orders AS
SELECT * FROM fact_clean_orders;

-- Step 6: Create covering indexes on customer and date keys to accelerate Cohort & RFM queries (< 1s)
CREATE INDEX idx_fact_cust_id ON fact_clean_orders(customer_unique_id);
CREATE INDEX idx_fact_order_month ON fact_clean_orders(order_month_date);