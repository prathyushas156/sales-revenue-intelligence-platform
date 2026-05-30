-- ============================================================================
-- BUSINESS ANALYTICS QUERIES
-- Sales Performance Optimization & Revenue Intelligence Platform
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. REGIONAL SALES PERFORMANCE
-- Uses CTEs, window functions, and aggregate filtering
-- ----------------------------------------------------------------------------

WITH regional_sales AS (
    SELECT
        r.region,
        d.year,
        d.quarter,
        COUNT(DISTINCT f.sales_sk) AS order_count,
        SUM(v.net_revenue) AS total_revenue,
        SUM(v.gross_profit) AS total_gross_profit,
        SUM(v.total_cost) AS total_cost,
        AVG(v.net_revenue) AS avg_order_value
    FROM fact_sales f
    JOIN vw_sales_enriched v ON f.sales_sk = v.sales_sk
    JOIN dim_sales_reps r ON f.rep_sk = r.rep_sk
    JOIN dim_date d ON f.date_sk = d.date_sk
    GROUP BY r.region, d.year, d.quarter
),
ranked_regions AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY year, quarter ORDER BY total_revenue DESC) AS revenue_rank,
        SUM(total_revenue) OVER (PARTITION BY year, quarter) AS quarter_total,
        ROUND(100.0 * total_revenue / SUM(total_revenue) OVER (PARTITION BY year, quarter), 2) AS revenue_contribution_pct
    FROM regional_sales
)
SELECT
    region,
    year,
    quarter,
    order_count,
    ROUND(total_revenue, 2) AS total_revenue,
    ROUND(total_gross_profit, 2) AS total_gross_profit,
    ROUND(100.0 * total_gross_profit / NULLIF(total_revenue, 0), 2) AS gross_margin_pct,
    ROUND(avg_order_value, 2) AS avg_order_value,
    revenue_rank,
    revenue_contribution_pct
FROM ranked_regions
ORDER BY year DESC, quarter DESC, revenue_rank;


-- ----------------------------------------------------------------------------
-- 2. TOP-PERFORMING SALES REPS
-- Window functions: ranking, running totals, percent of team
-- ----------------------------------------------------------------------------

WITH rep_performance AS (
    SELECT
        r.rep_id,
        r.rep_name,
        r.region,
        r.experience_level,
        r.monthly_target_sales,
        d.year,
        d.month,
        COUNT(DISTINCT f.sales_sk) AS orders,
        SUM(v.net_revenue) AS revenue,
        SUM(v.gross_profit) AS gross_profit
    FROM fact_sales f
    JOIN vw_sales_enriched v ON f.sales_sk = v.sales_sk
    JOIN dim_sales_reps r ON f.rep_sk = r.rep_sk
    JOIN dim_date d ON f.date_sk = d.date_sk
    GROUP BY r.rep_id, r.rep_name, r.region, r.experience_level,
             r.monthly_target_sales, d.year, d.month
),
rep_with_target AS (
    SELECT
        *,
        ROUND(100.0 * revenue / NULLIF(monthly_target_sales, 0), 2) AS target_achievement_pct,
        RANK() OVER (PARTITION BY year, month ORDER BY revenue DESC) AS monthly_rank,
        SUM(revenue) OVER (PARTITION BY year, month) AS team_monthly_revenue,
        ROUND(100.0 * revenue / SUM(revenue) OVER (PARTITION BY year, month), 2) AS revenue_share_pct
    FROM rep_performance
)
SELECT
    rep_name,
    region,
    experience_level,
    year,
    month,
    orders,
    ROUND(revenue, 2) AS revenue,
    ROUND(gross_profit, 2) AS gross_profit,
    ROUND(monthly_target_sales, 2) AS monthly_target,
    target_achievement_pct,
    monthly_rank,
    revenue_share_pct
FROM rep_with_target
WHERE monthly_rank <= 10
ORDER BY year DESC, month DESC, monthly_rank;


-- ----------------------------------------------------------------------------
-- 3. BOTTOM-PERFORMING REGIONS (Underperformers Detection)
-- Subquery + CASE for risk classification
-- ----------------------------------------------------------------------------

WITH region_ytd AS (
    SELECT
        r.region,
        d.year,
        SUM(v.net_revenue) AS ytd_revenue,
        SUM(v.gross_profit) AS ytd_profit,
        COUNT(DISTINCT f.sales_sk) AS ytd_orders,
        COUNT(DISTINCT f.customer_sk) AS unique_customers
    FROM fact_sales f
    JOIN vw_sales_enriched v ON f.sales_sk = v.sales_sk
    JOIN dim_sales_reps r ON f.rep_sk = r.rep_sk
    JOIN dim_date d ON f.date_sk = d.date_sk
    WHERE d.full_date >= DATE_TRUNC('year', CURRENT_DATE)
    GROUP BY r.region, d.year
),
region_benchmark AS (
    SELECT
        AVG(ytd_revenue) AS avg_region_revenue,
        STDDEV(ytd_revenue) AS stddev_region_revenue
    FROM region_ytd
)
SELECT
    ry.region,
    ry.year,
    ROUND(ry.ytd_revenue, 2) AS ytd_revenue,
    ROUND(ry.ytd_profit, 2) AS ytd_profit,
    ry.ytd_orders,
    ry.unique_customers,
    ROUND(rb.avg_region_revenue, 2) AS benchmark_revenue,
    ROUND(100.0 * (ry.ytd_revenue - rb.avg_region_revenue) / NULLIF(rb.avg_region_revenue, 0), 2) AS pct_vs_benchmark,
    CASE
        WHEN ry.ytd_revenue < rb.avg_region_revenue - rb.stddev_region_revenue THEN 'HIGH RISK'
        WHEN ry.ytd_revenue < rb.avg_region_revenue THEN 'UNDERPERFORMING'
        WHEN ry.ytd_revenue >= rb.avg_region_revenue + rb.stddev_region_revenue THEN 'TOP PERFORMER'
        ELSE 'ON TRACK'
    END AS performance_status
FROM region_ytd ry
CROSS JOIN region_benchmark rb
ORDER BY ytd_revenue ASC;


-- ----------------------------------------------------------------------------
-- 4. PRODUCT PROFITABILITY ANALYSIS
-- Pareto-style contribution with cumulative percentages
-- ----------------------------------------------------------------------------

WITH product_metrics AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        p.sub_category,
        p.unit_cost,
        p.unit_price,
        SUM(f.quantity) AS units_sold,
        SUM(v.net_revenue) AS total_revenue,
        SUM(v.total_cost) AS total_cost,
        SUM(v.gross_profit) AS gross_profit,
        ROUND(AVG(f.discount_percent), 2) AS avg_discount_pct
    FROM fact_sales f
    JOIN vw_sales_enriched v ON f.sales_sk = v.sales_sk
    JOIN dim_products p ON f.product_sk = p.product_sk
    GROUP BY p.product_id, p.product_name, p.category, p.sub_category, p.unit_cost, p.unit_price
),
ranked_products AS (
    SELECT
        *,
        ROUND(100.0 * gross_profit / NULLIF(total_revenue, 0), 2) AS margin_pct,
        RANK() OVER (ORDER BY gross_profit DESC) AS profit_rank,
        SUM(gross_profit) OVER () AS total_company_profit,
        ROUND(100.0 * gross_profit / SUM(gross_profit) OVER (), 2) AS profit_contribution_pct,
        SUM(gross_profit) OVER (ORDER BY gross_profit DESC) AS cumulative_profit,
        ROUND(100.0 * SUM(gross_profit) OVER (ORDER BY gross_profit DESC) /
              SUM(gross_profit) OVER (), 2) AS cumulative_profit_pct
    FROM product_metrics
)
SELECT
    product_id,
    product_name,
    category,
    units_sold,
    ROUND(total_revenue, 2) AS total_revenue,
    ROUND(gross_profit, 2) AS gross_profit,
    margin_pct,
    avg_discount_pct,
    profit_rank,
    profit_contribution_pct,
    cumulative_profit_pct,
    CASE WHEN cumulative_profit_pct <= 80 THEN 'A - Top 80% Profit' ELSE 'B - Long Tail' END AS pareto_class
FROM ranked_products
ORDER BY profit_rank
LIMIT 50;


-- ----------------------------------------------------------------------------
-- 5. CUSTOMER SEGMENTATION ANALYSIS
-- ----------------------------------------------------------------------------

WITH segment_metrics AS (
    SELECT
        c.segment,
        COUNT(DISTINCT c.customer_sk) AS customer_count,
        COUNT(DISTINCT f.sales_sk) AS total_orders,
        SUM(v.net_revenue) AS segment_revenue,
        SUM(v.gross_profit) AS segment_profit,
        AVG(v.net_revenue) AS avg_order_value,
        AVG(c.customer_lifetime_value) AS avg_clv,
        AVG(f.discount_percent) AS avg_discount
    FROM fact_sales f
    JOIN vw_sales_enriched v ON f.sales_sk = v.sales_sk
    JOIN dim_customers c ON f.customer_sk = c.customer_sk
    GROUP BY c.segment
)
SELECT
    segment,
    customer_count,
    total_orders,
    ROUND(segment_revenue, 2) AS segment_revenue,
    ROUND(segment_profit, 2) AS segment_profit,
    ROUND(100.0 * segment_profit / NULLIF(segment_revenue, 0), 2) AS margin_pct,
    ROUND(avg_order_value, 2) AS avg_order_value,
    ROUND(avg_clv, 2) AS avg_clv,
    ROUND(avg_discount, 2) AS avg_discount_pct,
    ROUND(100.0 * segment_revenue / SUM(segment_revenue) OVER (), 2) AS revenue_contribution_pct,
    RANK() OVER (ORDER BY segment_revenue DESC) AS segment_rank
FROM segment_metrics
ORDER BY segment_revenue DESC;


-- ----------------------------------------------------------------------------
-- 6. DISCOUNT IMPACT ON REVENUE
-- Compare discounted vs non-discounted transactions
-- ----------------------------------------------------------------------------

WITH discount_bands AS (
    SELECT
        CASE
            WHEN f.discount_percent = 0 THEN 'No Discount'
            WHEN f.discount_percent <= 5 THEN '1-5%'
            WHEN f.discount_percent <= 15 THEN '6-15%'
            WHEN f.discount_percent <= 25 THEN '16-25%'
            ELSE '26%+'
        END AS discount_band,
        COUNT(DISTINCT f.sales_sk) AS order_count,
        SUM(f.quantity) AS units_sold,
        SUM(v.gross_revenue) AS list_revenue,
        SUM(v.net_revenue) AS net_revenue,
        SUM(v.gross_profit) AS gross_profit,
        AVG(f.discount_percent) AS avg_discount
    FROM fact_sales f
    JOIN vw_sales_enriched v ON f.sales_sk = v.sales_sk
    GROUP BY 1
),
with_impact AS (
    SELECT
        *,
        ROUND(list_revenue - net_revenue, 2) AS discount_cost,
        ROUND(100.0 * gross_profit / NULLIF(net_revenue, 0), 2) AS margin_pct,
        ROUND(net_revenue / NULLIF(order_count, 0), 2) AS aov
    FROM discount_bands
)
SELECT
    discount_band,
    order_count,
    units_sold,
    ROUND(list_revenue, 2) AS list_revenue,
    ROUND(net_revenue, 2) AS net_revenue,
    discount_cost,
    ROUND(gross_profit, 2) AS gross_profit,
    margin_pct,
    aov,
    ROUND(100.0 * order_count / SUM(order_count) OVER (), 2) AS pct_of_orders
FROM with_impact
ORDER BY
    CASE discount_band
        WHEN 'No Discount' THEN 1 WHEN '1-5%' THEN 2 WHEN '6-15%' THEN 3
        WHEN '16-25%' THEN 4 ELSE 5
    END;


-- ----------------------------------------------------------------------------
-- 7. MoM AND YoY GROWTH ANALYSIS
-- Time intelligence with LAG window functions
-- ----------------------------------------------------------------------------

WITH monthly_revenue AS (
    SELECT
        d.year,
        d.month,
        d.month_name,
        MIN(d.full_date) AS month_start,
        SUM(v.net_revenue) AS revenue,
        SUM(v.gross_profit) AS gross_profit,
        COUNT(DISTINCT f.sales_sk) AS orders
    FROM fact_sales f
    JOIN vw_sales_enriched v ON f.sales_sk = v.sales_sk
    JOIN dim_date d ON f.date_sk = d.date_sk
    GROUP BY d.year, d.month, d.month_name
),
growth_metrics AS (
    SELECT
        year,
        month,
        month_name,
        month_start,
        revenue,
        gross_profit,
        orders,
        LAG(revenue) OVER (ORDER BY year, month) AS prev_month_revenue,
        LAG(revenue, 12) OVER (ORDER BY year, month) AS prev_year_revenue,
        SUM(revenue) OVER (ORDER BY year, month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS rolling_3m_revenue
    FROM monthly_revenue
)
SELECT
    year,
    month,
    month_name,
    ROUND(revenue, 2) AS revenue,
    ROUND(gross_profit, 2) AS gross_profit,
    orders,
    ROUND(prev_month_revenue, 2) AS prev_month_revenue,
    ROUND(100.0 * (revenue - prev_month_revenue) / NULLIF(prev_month_revenue, 0), 2) AS mom_growth_pct,
    ROUND(prev_year_revenue, 2) AS prev_year_same_month_revenue,
    ROUND(100.0 * (revenue - prev_year_revenue) / NULLIF(prev_year_revenue, 0), 2) AS yoy_growth_pct,
    ROUND(rolling_3m_revenue, 2) AS rolling_3m_revenue
FROM growth_metrics
ORDER BY year DESC, month DESC;


-- ----------------------------------------------------------------------------
-- 8. ROLLING 3-MONTH REVENUE TRENDS BY CATEGORY
-- Partitioning logic with window frames
-- ----------------------------------------------------------------------------

WITH monthly_category AS (
    SELECT
        d.year,
        d.month,
        p.category,
        SUM(v.net_revenue) AS revenue
    FROM fact_sales f
    JOIN vw_sales_enriched v ON f.sales_sk = v.sales_sk
    JOIN dim_products p ON f.product_sk = p.product_sk
    JOIN dim_date d ON f.date_sk = d.date_sk
    GROUP BY d.year, d.month, p.category
),
rolling AS (
    SELECT
        year,
        month,
        category,
        revenue,
        AVG(revenue) OVER (
            PARTITION BY category
            ORDER BY year, month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ) AS rolling_3m_avg_revenue,
        SUM(revenue) OVER (
            PARTITION BY category
            ORDER BY year, month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ) AS rolling_3m_total_revenue,
        LAG(revenue, 1) OVER (PARTITION BY category ORDER BY year, month) AS prev_month_revenue
    FROM monthly_category
)
SELECT
    year,
    month,
    category,
    ROUND(revenue, 2) AS monthly_revenue,
    ROUND(rolling_3m_avg_revenue, 2) AS rolling_3m_avg,
    ROUND(rolling_3m_total_revenue, 2) AS rolling_3m_total,
    ROUND(100.0 * (revenue - prev_month_revenue) / NULLIF(prev_month_revenue, 0), 2) AS mom_change_pct,
    ROUND(100.0 * revenue / SUM(revenue) OVER (PARTITION BY year, month), 2) AS category_share_pct
FROM rolling
ORDER BY year DESC, month DESC, category;


-- ----------------------------------------------------------------------------
-- 9. CATEGORY-WISE CONTRIBUTION ANALYSIS
-- ----------------------------------------------------------------------------

WITH category_totals AS (
    SELECT
        p.category,
        COUNT(DISTINCT f.sales_sk) AS orders,
        SUM(f.quantity) AS units,
        SUM(v.net_revenue) AS revenue,
        SUM(v.gross_profit) AS profit,
        SUM(v.total_cost) AS cost
    FROM fact_sales f
    JOIN vw_sales_enriched v ON f.sales_sk = v.sales_sk
    JOIN dim_products p ON f.product_sk = p.product_sk
    GROUP BY p.category
)
SELECT
    category,
    orders,
    units,
    ROUND(revenue, 2) AS revenue,
    ROUND(profit, 2) AS gross_profit,
    ROUND(100.0 * profit / NULLIF(revenue, 0), 2) AS margin_pct,
    ROUND(100.0 * revenue / SUM(revenue) OVER (), 2) AS revenue_contribution_pct,
    ROUND(100.0 * profit / SUM(profit) OVER (), 2) AS profit_contribution_pct,
    RANK() OVER (ORDER BY revenue DESC) AS revenue_rank,
    NTILE(4) OVER (ORDER BY revenue DESC) AS revenue_quartile
FROM category_totals
ORDER BY revenue DESC;


-- ----------------------------------------------------------------------------
-- 10. KPI DASHBOARD SUMMARY (Single-row executive snapshot)
-- ----------------------------------------------------------------------------

SELECT
    ROUND(SUM(v.net_revenue), 2) AS total_revenue,
    ROUND(SUM(v.total_cost), 2) AS total_cost,
    ROUND(SUM(v.gross_profit), 2) AS gross_profit,
    ROUND(100.0 * SUM(v.gross_profit) / NULLIF(SUM(v.net_revenue), 0), 2) AS net_profit_margin_pct,
    ROUND(SUM(v.net_revenue) / NULLIF(COUNT(DISTINCT f.sales_sk), 0), 2) AS avg_order_value,
    COUNT(DISTINCT f.customer_sk) AS unique_customers,
    COUNT(DISTINCT f.sales_sk) AS total_orders,
    ROUND(AVG(f.discount_percent), 2) AS avg_discount_pct
FROM fact_sales f
JOIN vw_sales_enriched v ON f.sales_sk = v.sales_sk;


-- ----------------------------------------------------------------------------
-- 11. CUSTOMER RETENTION RATE
-- Customers who purchased in consecutive periods
-- ----------------------------------------------------------------------------

WITH customer_periods AS (
    SELECT DISTINCT
        f.customer_sk,
        d.year,
        d.quarter
    FROM fact_sales f
    JOIN dim_date d ON f.date_sk = d.date_sk
),
retention_calc AS (
    SELECT
        cp1.year,
        cp1.quarter,
        COUNT(DISTINCT cp1.customer_sk) AS active_customers,
        COUNT(DISTINCT cp2.customer_sk) AS retained_customers
    FROM customer_periods cp1
    LEFT JOIN customer_periods cp2
        ON cp1.customer_sk = cp2.customer_sk
        AND (
            (cp2.year = cp1.year AND cp2.quarter = cp1.quarter + 1)
            OR (cp2.year = cp1.year + 1 AND cp1.quarter = 4 AND cp2.quarter = 1)
        )
    GROUP BY cp1.year, cp1.quarter
)
SELECT
    year,
    quarter,
    active_customers,
    retained_customers,
    ROUND(100.0 * retained_customers / NULLIF(active_customers, 0), 2) AS retention_rate_pct
FROM retention_calc
ORDER BY year DESC, quarter DESC;
