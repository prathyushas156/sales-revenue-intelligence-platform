-- ============================================================================
-- Sales Revenue Intelligence Platform - PostgreSQL DDL
-- Star Schema with Surrogate Keys
-- ============================================================================

-- Drop existing objects (idempotent setup)
DROP TABLE IF EXISTS fact_sales CASCADE;
DROP TABLE IF EXISTS dim_date CASCADE;
DROP TABLE IF EXISTS dim_products CASCADE;
DROP TABLE IF EXISTS dim_sales_reps CASCADE;
DROP TABLE IF EXISTS dim_customers CASCADE;

-- ============================================================================
-- DIMENSION TABLES
-- ============================================================================

CREATE TABLE dim_products (
    product_sk          SERIAL PRIMARY KEY,          -- Surrogate key
    product_id          VARCHAR(10) NOT NULL UNIQUE, -- Natural/business key
    product_name        VARCHAR(200) NOT NULL,
    category            VARCHAR(50) NOT NULL,
    sub_category        VARCHAR(50) NOT NULL,
    unit_cost           NUMERIC(12, 2) NOT NULL,
    unit_price          NUMERIC(12, 2) NOT NULL,
    supplier            VARCHAR(100),
    launch_date         DATE NOT NULL,
    is_current          BOOLEAN DEFAULT TRUE,
    effective_from      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    effective_to        TIMESTAMP DEFAULT '9999-12-31'::TIMESTAMP
);

CREATE TABLE dim_sales_reps (
    rep_sk              SERIAL PRIMARY KEY,
    rep_id              VARCHAR(10) NOT NULL UNIQUE,
    rep_name            VARCHAR(100) NOT NULL,
    region              VARCHAR(20) NOT NULL CHECK (region IN ('North', 'South', 'East', 'West')),
    experience_level    VARCHAR(20) NOT NULL,
    monthly_target_sales NUMERIC(14, 2) NOT NULL,
    joining_date        DATE NOT NULL,
    is_current          BOOLEAN DEFAULT TRUE
);

CREATE TABLE dim_customers (
    customer_sk         SERIAL PRIMARY KEY,
    customer_id         VARCHAR(10) NOT NULL UNIQUE,
    customer_name       VARCHAR(200) NOT NULL,
    segment             VARCHAR(20) NOT NULL,
    city                VARCHAR(100),
    state               VARCHAR(5),
    customer_lifetime_value NUMERIC(14, 2),
    is_current          BOOLEAN DEFAULT TRUE
);

-- Date dimension (conformed dimension)
CREATE TABLE dim_date (
    date_sk             INTEGER PRIMARY KEY,         -- YYYYMMDD format
    full_date           DATE NOT NULL UNIQUE,
    year                INTEGER NOT NULL,
    quarter             INTEGER NOT NULL,
    month               INTEGER NOT NULL,
    month_name          VARCHAR(20) NOT NULL,
    day_of_month        INTEGER NOT NULL,
    day_of_week         INTEGER NOT NULL,
    day_name            VARCHAR(20) NOT NULL,
    week_of_year        INTEGER NOT NULL,
    is_weekend          BOOLEAN NOT NULL,
    is_holiday_season   BOOLEAN NOT NULL,
    fiscal_year         INTEGER NOT NULL,
    fiscal_quarter      INTEGER NOT NULL
);

-- ============================================================================
-- FACT TABLE
-- ============================================================================

CREATE TABLE fact_sales (
    sales_sk            BIGSERIAL PRIMARY KEY,       -- Surrogate key
    sales_id            VARCHAR(10) NOT NULL UNIQUE, -- Natural key
    date_sk               INTEGER NOT NULL REFERENCES dim_date(date_sk),
    product_sk            INTEGER NOT NULL REFERENCES dim_products(product_sk),
    rep_sk                INTEGER NOT NULL REFERENCES dim_sales_reps(rep_sk),
    customer_sk           INTEGER NOT NULL REFERENCES dim_customers(customer_sk),
    quantity              INTEGER NOT NULL CHECK (quantity > 0),
    discount_percent      NUMERIC(5, 2) NOT NULL DEFAULT 0,
    sales_channel         VARCHAR(30) NOT NULL,
    payment_method        VARCHAR(30) NOT NULL,
    shipping_cost         NUMERIC(10, 2) NOT NULL DEFAULT 0,
    -- Degenerate dimensions
    sales_id_bk           VARCHAR(10) GENERATED ALWAYS AS (sales_id) STORED
);

-- ============================================================================
-- INDEXES FOR ANALYTICS PERFORMANCE
-- ============================================================================

CREATE INDEX idx_fact_sales_date ON fact_sales(date_sk);
CREATE INDEX idx_fact_sales_product ON fact_sales(product_sk);
CREATE INDEX idx_fact_sales_rep ON fact_sales(rep_sk);
CREATE INDEX idx_fact_sales_customer ON fact_sales(customer_sk);
CREATE INDEX idx_fact_sales_channel ON fact_sales(sales_channel);
CREATE INDEX idx_dim_products_category ON dim_products(category);
CREATE INDEX idx_dim_sales_reps_region ON dim_sales_reps(region);
CREATE INDEX idx_dim_customers_segment ON dim_customers(segment);

-- Composite indexes for common query patterns
CREATE INDEX idx_fact_sales_date_product ON fact_sales(date_sk, product_sk);
CREATE INDEX idx_fact_sales_date_rep ON fact_sales(date_sk, rep_sk);

-- ============================================================================
-- STAGING TABLES (ETL landing zone)
-- ============================================================================

CREATE TABLE IF NOT EXISTS staging_dim_products (LIKE dim_products INCLUDING ALL);
CREATE TABLE IF NOT EXISTS staging_dim_sales_reps (LIKE dim_sales_reps INCLUDING ALL);
CREATE TABLE IF NOT EXISTS staging_dim_customers (LIKE dim_customers INCLUDING ALL);
CREATE TABLE IF NOT EXISTS staging_fact_sales (
    sales_id            VARCHAR(10),
    sale_date           DATE,
    product_id          VARCHAR(10),
    rep_id              VARCHAR(10),
    customer_id         VARCHAR(10),
    quantity            INTEGER,
    discount_percent    NUMERIC(5, 2),
    sales_channel       VARCHAR(30),
    payment_method      VARCHAR(30),
    shipping_cost       NUMERIC(10, 2)
);

-- ============================================================================
-- ANALYTICAL VIEWS (Semantic Layer)
-- ============================================================================

CREATE OR REPLACE VIEW vw_sales_enriched AS
SELECT
    f.sales_sk,
    f.sales_id,
    d.full_date AS sale_date,
    d.year,
    d.quarter,
    d.month,
    d.month_name,
    d.is_holiday_season,
    p.product_id,
    p.product_name,
    p.category,
    p.sub_category,
    p.unit_cost,
    p.unit_price,
    r.rep_id,
    r.rep_name,
    r.region,
    r.experience_level,
    r.monthly_target_sales,
    c.customer_id,
    c.customer_name,
    c.segment,
    c.city,
    c.state,
    c.customer_lifetime_value,
    f.quantity,
    f.discount_percent,
    f.sales_channel,
    f.payment_method,
    f.shipping_cost,
    -- Calculated measures
    (p.unit_price * f.quantity) AS gross_revenue,
    (p.unit_price * f.quantity * (1 - f.discount_percent / 100.0)) AS net_revenue,
    (p.unit_cost * f.quantity) AS total_cost,
    (p.unit_price * f.quantity * (1 - f.discount_percent / 100.0)) - (p.unit_cost * f.quantity) - f.shipping_cost AS gross_profit
FROM fact_sales f
JOIN dim_date d ON f.date_sk = d.date_sk
JOIN dim_products p ON f.product_sk = p.product_sk
JOIN dim_sales_reps r ON f.rep_sk = r.rep_sk
JOIN dim_customers c ON f.customer_sk = c.customer_sk;

COMMENT ON TABLE fact_sales IS 'Central fact table: one row per sales transaction';
COMMENT ON COLUMN dim_products.product_sk IS 'Surrogate key - immutable warehouse identifier';
COMMENT ON COLUMN dim_products.product_id IS 'Natural business key from source system';
