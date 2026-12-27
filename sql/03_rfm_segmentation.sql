-- 03_rfm_segmentation.sql
-- Purpose: Calculate Recency, Frequency, and Monetary (RFM) metrics per
--          customer_unique_id, derive customer-level AOV and Historical CLV,
--          and assign quintile scores (1–5) via NTILE(5) for behavioral
--          segmentation and Pareto revenue concentration modeling.

WITH snapshot AS (
    -- Step 1: Set reference snapshot date (1 day after the latest clean transaction)
    --         to anchor Recency calculations consistently across the customer base
    SELECT DATETIME(MAX(order_purchase_timestamp), '+1 day') AS snapshot_date
    FROM fact_clean_orders
),
customer_rfm_raw AS (
    -- Step 2: Aggregate customer-level behavioral and financial KPIs from clean orders
    SELECT 
        f.customer_unique_id,
        MAX(f.customer_state) AS customer_state,
        -- Recency: Days elapsed since the customer's most recent completed purchase
        CAST(JULIANDAY(s.snapshot_date) - JULIANDAY(MAX(f.order_purchase_timestamp)) AS INTEGER) AS recency_days,
        -- Frequency: Total count of distinct completed orders
        COUNT(DISTINCT f.order_id) AS frequency_orders,
        -- Monetary: Total cumulative net revenue (Historical CLV)
        ROUND(SUM(f.revenue), 2) AS monetary_revenue,
        -- Average Order Value (AOV): Mean net spend per transaction
        ROUND(SUM(f.revenue) / COUNT(DISTINCT f.order_id), 2) AS customer_aov,
        MIN(f.order_purchase_timestamp) AS first_purchase_date,
        MAX(f.order_purchase_timestamp) AS last_purchase_date
    FROM fact_clean_orders f
    CROSS JOIN snapshot s
    GROUP BY f.customer_unique_id
),
rfm_scored AS (
    -- Step 3: Partition customers into quintiles (1–5) across each RFM dimension
    SELECT 
        *,
        -- Recency ordered DESC so fewest days since last purchase receives the highest score (5)
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        -- Frequency ordered ASC (with monetary tie-breaker to prevent skewed buckets in 1x-order data)
        NTILE(5) OVER (ORDER BY frequency_orders ASC, monetary_revenue ASC) AS f_score,
        -- Monetary ordered ASC so highest cumulative spenders receive the highest score (5)
        NTILE(5) OVER (ORDER BY monetary_revenue ASC) AS m_score
    FROM customer_rfm_raw
)
-- Step 4: Project final RFM features, concatenated RFM cell code, and composite average score
--         ordered by Historical CLV descending for downstream Pareto 80/20 analysis
SELECT 
    customer_unique_id,
    customer_state,
    recency_days,
    frequency_orders,
    monetary_revenue,
    customer_aov,
    first_purchase_date,
    last_purchase_date,
    r_score,
    f_score,
    m_score,
    (CAST(r_score AS TEXT) || CAST(f_score AS TEXT) || CAST(m_score AS TEXT)) AS rfm_cell,
    ROUND((r_score + f_score + m_score) / 3.0, 2) AS rfm_avg_score
FROM rfm_scored
ORDER BY monetary_revenue DESC;