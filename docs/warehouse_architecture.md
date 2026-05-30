# Data Warehouse Architecture
## Sales Revenue Intelligence Platform

---

## Architecture Overview

This platform implements a **Kimball-style star schema** optimized for analytical query performance, self-service BI, and portfolio demonstration of enterprise analytics engineering practices.

```
┌─────────────────────────────────────────────────────────────────────┐
│                     PRESENTATION LAYER                              │
│  Power BI Dashboards │ Executive Reports │ Predictive Insights      │
└──────────────────────────────┬──────────────────────────────────────┘
                               │
┌──────────────────────────────▼──────────────────────────────────────┐
│                     SEMANTIC / ANALYTICS LAYER                      │
│  DAX Measures │ RLS Roles │ vw_sales_enriched │ KPI Definitions     │
└──────────────────────────────┬──────────────────────────────────────┘
                               │
┌──────────────────────────────▼──────────────────────────────────────┐
│                     DATA WAREHOUSE (PostgreSQL)                       │
│                                                                     │
│   ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐          │
│   │dim_date  │  │dim_prod  │  │dim_reps  │  │dim_cust  │          │
│   └────┬─────┘  └────┬─────┘  └────┬─────┘  └────┬─────┘          │
│        │             │             │             │                  │
│        └─────────────┴──────┬──────┴─────────────┘                  │
│                             │                                       │
│                      ┌──────▼──────┐                                │
│                      │ fact_sales  │                                │
│                      └─────────────┘                                │
└──────────────────────────────┬──────────────────────────────────────┘
                               │
┌──────────────────────────────▼──────────────────────────────────────┐
│                     ETL / DATA ENGINEERING LAYER                    │
│  Python Generator │ CSV Export │ Staging Tables │ Surrogate Keys   │
└──────────────────────────────┬──────────────────────────────────────┘
                               │
┌──────────────────────────────▼──────────────────────────────────────┐
│                     SOURCE / RAW DATA LAYER                         │
│  dim_products.csv │ dim_sales_reps.csv │ dim_customers.csv          │
│  fact_sales.csv (120K+ rows)                                        │
└─────────────────────────────────────────────────────────────────────┘
```

---

## Design Decisions

### Why Star Schema?

| Consideration | Decision | Rationale |
|---------------|----------|-----------|
| Query pattern | Star schema | BI tools (Power BI) join fact to dimensions efficiently |
| User audience | Analysts + executives | Denormalized dimensions simplify self-service |
| Data volume | ~120K fact rows | Star schema performs well; no snowflake overhead needed |
| Conformed dimensions | dim_date shared | Enables cross-fact analysis if expanded later |

### Surrogate Key Strategy

| Table | Natural Key | Surrogate Key | Strategy |
|-------|-------------|---------------|----------|
| dim_products | product_id (P00001) | product_sk (SERIAL) | Integer SK for join performance; SCD Type 2 ready |
| dim_sales_reps | rep_id (R0001) | rep_sk (SERIAL) | Immutable even if rep_id changes in source |
| dim_customers | customer_id (C000001) | customer_sk (SERIAL) | Supports future merge/dedup |
| dim_date | full_date | date_sk (YYYYMMDD) | Smart key — human-readable, no lookup needed |
| fact_sales | sales_id (S0000001) | sales_sk (BIGSERIAL) | Handles reprocessing without ID collision |

**Benefits:**
- Join performance: integer keys vs. string keys
- SCD support: natural keys can change without breaking fact history
- Source independence: warehouse keys decoupled from operational systems

---

## ETL Pipeline

### Phase 1: Extract
- Python script generates synthetic CSV files
- Simulates realistic patterns: seasonality, regional demand, discounts
- Validates referential integrity before export

### Phase 2: Stage
- CSV files loaded into `staging_*` tables via `\copy`
- No transformations at this stage — raw landing zone

### Phase 3: Transform & Load
- Dimension tables populated with surrogate keys
- `dim_date` generated via `generate_series` (conformed calendar)
- Fact table loaded with FK lookups: natural key → surrogate key
- Post-load: `ANALYZE` for query planner statistics

### Phase 4: Serve
- `vw_sales_enriched` view pre-joins all dimensions with calculated measures
- Power BI connects via Import or DirectQuery
- Python analytics layer reads CSV or queries PostgreSQL

---

## Indexing Strategy

| Index | Columns | Purpose |
|-------|---------|---------|
| idx_fact_sales_date | date_sk | Time-based filtering (most common) |
| idx_fact_sales_date_product | date_sk, product_sk | Category trend queries |
| idx_fact_sales_date_rep | date_sk, rep_sk | Rep performance queries |
| idx_dim_products_category | category | Category slicer performance |
| idx_dim_sales_reps_region | region | Regional RLS and filtering |

---

## Scalability Considerations

### Current Scale
- 120K fact rows, 350 products, 80 reps, 8K customers
- Full table scans acceptable for portfolio/demo

### Production Scale (1M+ rows)
- **Partition fact_sales** by year/month on date_sk
- **Materialized views** for monthly aggregates
- **Columnar storage** (PostgreSQL Citus or migrate to BigQuery/Snowflake)
- **Incremental ETL** — load only new/changed records via staging merge

```sql
-- Example: Monthly partition (production)
CREATE TABLE fact_sales_2024 PARTITION OF fact_sales
    FOR VALUES FROM (20240101) TO (20250101);
```

---

## Security Architecture

| Layer | Mechanism |
|-------|-----------|
| Database | Role-based access: `analyst_read`, `etl_write`, `admin` |
| Power BI | Row-Level Security by region and rep |
| Data masking | Customer PII limited to name/city/state (synthetic data) |

---

## Technology Stack

| Component | Technology | Purpose |
|-----------|------------|---------|
| Data Generation | Python, pandas, numpy | Synthetic dataset creation |
| Data Warehouse | PostgreSQL 15+ | Star schema storage & SQL analytics |
| BI Platform | Power BI Desktop/Service | Dashboards & DAX |
| Predictive Analytics | Python, statsmodels, scikit-learn | Forecasting & optimization |
| Version Control | Git | Portfolio-ready repository |

---

## Future Enhancements

1. **dbt models** — Transform staging → marts with tests and documentation
2. **Airflow DAG** — Orchestrate daily ETL pipeline
3. **Real-time layer** — Kafka → staging for near-real-time dashboards
4. **Additional facts** — fact_returns, fact_inventory for full O2C analytics
5. **Data quality framework** — Great Expectations checks on every load
