-- 02_cohort_retention_analysis.sql
-- Purpose: Track monthly customer acquisition cohorts over a 12-month lifecycle
--          (Months 0–12) to compute Customer Retention Rate (%) and Net Revenue
--          Retention (NRR %) for behavioral drop-off and LTV modeling.

WITH customer_cohort_base AS (
    -- Step 1: Identify each unique customer's first purchase month (acquisition cohort)
    --         using a window function across all clean transactions
    SELECT 
        customer_unique_id,
        order_id,
        order_month_date,
        revenue,
        MIN(order_month_date) OVER (PARTITION BY customer_unique_id) AS acquisition_month_date
    FROM fact_clean_orders
),
cohort_activities AS (
    -- Step 2: Calculate the cohort_index (months elapsed since first purchase)
    --         for every subsequent order placed by the customer
    SELECT 
        customer_unique_id,
        order_id,
        STRFTIME('%Y-%m', acquisition_month_date) AS cohort_month,
        acquisition_month_date,
        order_month_date,
        (
            (CAST(STRFTIME('%Y', order_month_date) AS INTEGER) - CAST(STRFTIME('%Y', acquisition_month_date) AS INTEGER)) * 12 +
            (CAST(STRFTIME('%m', order_month_date) AS INTEGER) - CAST(STRFTIME('%m', acquisition_month_date) AS INTEGER))
        ) AS cohort_index,
        revenue
    FROM customer_cohort_base
),
cohort_aggregated AS (
    -- Step 3: Aggregate unique active buyers, order count, and total net revenue
    --         by acquisition cohort and lifecycle month (Months 0 to 12)
    SELECT 
        cohort_month,
        cohort_index,
        COUNT(DISTINCT customer_unique_id) AS active_customers,
        COUNT(DISTINCT order_id) AS total_orders,
        ROUND(SUM(revenue), 2) AS cohort_revenue
    FROM cohort_activities
    WHERE cohort_index BETWEEN 0 AND 12
    GROUP BY cohort_month, cohort_index
),
cohort_with_initial AS (
    -- Step 4: Attach Month 0 baseline headcount and baseline revenue to every row
    --         within the same cohort for percentage normalization
    SELECT 
        cohort_month,
        cohort_index,
        active_customers,
        FIRST_VALUE(active_customers) OVER (
            PARTITION BY cohort_month ORDER BY cohort_index ASC
        ) AS initial_cohort_customers,
        total_orders,
        cohort_revenue,
        FIRST_VALUE(cohort_revenue) OVER (
            PARTITION BY cohort_month ORDER BY cohort_index ASC
        ) AS initial_cohort_revenue
    FROM cohort_aggregated
)
-- Step 5: Compute final Customer Retention Rate (%) and Net Revenue Retention (NRR %)
SELECT 
    cohort_month,
    cohort_index,
    initial_cohort_customers,
    active_customers,
    ROUND(CAST(active_customers AS FLOAT) / initial_cohort_customers * 100.0, 2) AS retention_rate_pct,
    total_orders,
    cohort_revenue,
    initial_cohort_revenue,
    ROUND(cohort_revenue / initial_cohort_revenue * 100.0, 2) AS net_revenue_retention_pct
FROM cohort_with_initial
ORDER BY cohort_month ASC, cohort_index ASC;