-- ============================================================================
-- ETL: Load CSV data into PostgreSQL Star Schema
-- Run after 01_create_schema.sql and CSV export from Python generator
-- ============================================================================

-- Staging tables matching CSV column names (PascalCase from Python export)
DROP TABLE IF EXISTS staging_fact_sales;
DROP TABLE IF EXISTS staging_dim_products;
DROP TABLE IF EXISTS staging_dim_sales_reps;
DROP TABLE IF EXISTS staging_dim_customers;

CREATE TABLE staging_dim_products (
    "ProductID"         VARCHAR(10),
    "ProductName"       VARCHAR(200),
    "Category"          VARCHAR(50),
    "SubCategory"       VARCHAR(50),
    "UnitCost"          NUMERIC(12, 2),
    "UnitPrice"         NUMERIC(12, 2),
    "Supplier"          VARCHAR(100),
    "LaunchDate"        DATE
);

CREATE TABLE staging_dim_sales_reps (
    "RepID"                 VARCHAR(10),
    "RepName"               VARCHAR(100),
    "Region"                VARCHAR(20),
    "Experience_Level"      VARCHAR(20),
    "Monthly_Target_Sales"  NUMERIC(14, 2),
    "JoiningDate"           DATE
);

CREATE TABLE staging_dim_customers (
    "CustomerID"              VARCHAR(10),
    "CustomerName"            VARCHAR(200),
    "Segment"                 VARCHAR(20),
    "City"                    VARCHAR(100),
    "State"                   VARCHAR(5),
    "CustomerLifetimeValue"   NUMERIC(14, 2)
);

CREATE TABLE staging_fact_sales (
    "SalesID"           VARCHAR(10),
    "Date"              DATE,
    "ProductID"         VARCHAR(10),
    "RepID"             VARCHAR(10),
    "CustomerID"        VARCHAR(10),
    "Quantity"          INTEGER,
    "Discount_Percent"  NUMERIC(5, 2),
    "Sales_Channel"     VARCHAR(30),
    "Payment_Method"    VARCHAR(30),
    "Shipping_Cost"     NUMERIC(10, 2)
);

-- Populate date dimension (2023-01-01 to 2026-12-31)
INSERT INTO dim_date (
    date_sk, full_date, year, quarter, month, month_name,
    day_of_month, day_of_week, day_name, week_of_year,
    is_weekend, is_holiday_season, fiscal_year, fiscal_quarter
)
SELECT
    TO_CHAR(d, 'YYYYMMDD')::INTEGER,
    d::DATE,
    EXTRACT(YEAR FROM d)::INTEGER,
    EXTRACT(QUARTER FROM d)::INTEGER,
    EXTRACT(MONTH FROM d)::INTEGER,
    TRIM(TO_CHAR(d, 'Month')),
    EXTRACT(DAY FROM d)::INTEGER,
    EXTRACT(DOW FROM d)::INTEGER,
    TRIM(TO_CHAR(d, 'Day')),
    EXTRACT(WEEK FROM d)::INTEGER,
    EXTRACT(DOW FROM d) IN (0, 6),
    EXTRACT(MONTH FROM d) IN (11, 12),
    CASE WHEN EXTRACT(MONTH FROM d) >= 7 THEN EXTRACT(YEAR FROM d)::INTEGER + 1
         ELSE EXTRACT(YEAR FROM d)::INTEGER END,
    CASE WHEN EXTRACT(MONTH FROM d) IN (7, 8, 9) THEN 1
         WHEN EXTRACT(MONTH FROM d) IN (10, 11, 12) THEN 2
         WHEN EXTRACT(MONTH FROM d) IN (1, 2, 3) THEN 3
         ELSE 4 END
FROM generate_series('2023-01-01'::DATE, '2026-12-31'::DATE, '1 day'::INTERVAL) AS d
ON CONFLICT (date_sk) DO NOTHING;

-- Load CSVs via psql (adjust paths to your environment):
/*
\copy staging_dim_products FROM 'data/raw/dim_products.csv' WITH (FORMAT csv, HEADER true);
\copy staging_dim_sales_reps FROM 'data/raw/dim_sales_reps.csv' WITH (FORMAT csv, HEADER true);
\copy staging_dim_customers FROM 'data/raw/dim_customers.csv' WITH (FORMAT csv, HEADER true);
\copy staging_fact_sales FROM 'data/raw/fact_sales.csv' WITH (FORMAT csv, HEADER true);
*/

-- Transform staging -> warehouse dimensions
INSERT INTO dim_products (product_id, product_name, category, sub_category, unit_cost, unit_price, supplier, launch_date)
SELECT "ProductID", "ProductName", "Category", "SubCategory", "UnitCost", "UnitPrice", "Supplier", "LaunchDate"
FROM staging_dim_products
ON CONFLICT (product_id) DO NOTHING;

INSERT INTO dim_sales_reps (rep_id, rep_name, region, experience_level, monthly_target_sales, joining_date)
SELECT "RepID", "RepName", "Region", "Experience_Level", "Monthly_Target_Sales", "JoiningDate"
FROM staging_dim_sales_reps
ON CONFLICT (rep_id) DO NOTHING;

INSERT INTO dim_customers (customer_id, customer_name, segment, city, state, customer_lifetime_value)
SELECT "CustomerID", "CustomerName", "Segment", "City", "State", "CustomerLifetimeValue"
FROM staging_dim_customers
ON CONFLICT (customer_id) DO NOTHING;

-- Load fact with surrogate key lookups
INSERT INTO fact_sales (
    sales_id, date_sk, product_sk, rep_sk, customer_sk,
    quantity, discount_percent, sales_channel, payment_method, shipping_cost
)
SELECT
    s."SalesID",
    TO_CHAR(s."Date", 'YYYYMMDD')::INTEGER,
    p.product_sk,
    r.rep_sk,
    c.customer_sk,
    s."Quantity",
    s."Discount_Percent",
    s."Sales_Channel",
    s."Payment_Method",
    s."Shipping_Cost"
FROM staging_fact_sales s
JOIN dim_products p ON s."ProductID" = p.product_id
JOIN dim_sales_reps r ON s."RepID" = r.rep_id
JOIN dim_customers c ON s."CustomerID" = c.customer_id
ON CONFLICT (sales_id) DO NOTHING;

-- Validation queries
SELECT 'dim_products' AS tbl, COUNT(*) AS rows FROM dim_products
UNION ALL SELECT 'dim_sales_reps', COUNT(*) FROM dim_sales_reps
UNION ALL SELECT 'dim_customers', COUNT(*) FROM dim_customers
UNION ALL SELECT 'dim_date', COUNT(*) FROM dim_date
UNION ALL SELECT 'fact_sales', COUNT(*) FROM fact_sales;

-- Post-load statistics
ANALYZE fact_sales;
ANALYZE dim_products;
ANALYZE dim_sales_reps;
ANALYZE dim_customers;
ANALYZE dim_date;
