# Data Dictionary
## Sales Revenue Intelligence Platform

---

## Overview

This document defines all tables, columns, data types, business rules, and relationships in the enterprise star schema data warehouse.

**Last Updated:** 2026-05-30  
**Schema Version:** 1.0  
**Grain:** One row per sales transaction (fact_sales)

---

## Dimension Tables

### dim_products

| Column | Data Type | Nullable | Description | Business Rules |
|--------|-----------|----------|-------------|----------------|
| product_sk | INTEGER | NO | Surrogate key (PK) | Auto-increment, immutable |
| product_id | VARCHAR(10) | NO | Natural business key | Format: P00001–P00350, unique |
| product_name | VARCHAR(200) | NO | Product display name | Includes variant suffix |
| category | VARCHAR(50) | NO | Top-level product category | 6 categories: Electronics, Apparel, Home & Garden, Sports, Beauty, Grocery |
| sub_category | VARCHAR(50) | NO | Product sub-category | Must belong to parent category |
| unit_cost | NUMERIC(12,2) | NO | Cost per unit (COGS) | Always < unit_price |
| unit_price | NUMERIC(12,2) | NO | List price per unit | Margin typically 18–55% |
| supplier | VARCHAR(100) | YES | Primary supplier name | One of 8 approved suppliers |
| launch_date | DATE | NO | Product launch date | Must be ≤ current date |
| is_current | BOOLEAN | YES | SCD Type 2 flag | Default TRUE |
| effective_from | TIMESTAMP | YES | SCD effective start | Default CURRENT_TIMESTAMP |
| effective_to | TIMESTAMP | YES | SCD effective end | Default 9999-12-31 |

**Row Count:** ~350  
**Slowly Changing Dimension:** Type 2 ready (price/cost changes tracked)

---

### dim_sales_reps

| Column | Data Type | Nullable | Description | Business Rules |
|--------|-----------|----------|-------------|----------------|
| rep_sk | INTEGER | NO | Surrogate key (PK) | Auto-increment |
| rep_id | VARCHAR(10) | NO | Natural business key | Format: R0001–R0080 |
| rep_name | VARCHAR(100) | NO | Full name | First + Last |
| region | VARCHAR(20) | NO | Sales territory | North, South, East, West |
| experience_level | VARCHAR(20) | NO | Seniority tier | Junior, Mid-Level, Senior, Lead |
| monthly_target_sales | NUMERIC(14,2) | NO | Monthly revenue target ($) | Range: $80K–$350K by level |
| joining_date | DATE | NO | Employment start date | Used for tenure analysis |
| is_current | BOOLEAN | YES | Active employee flag | Default TRUE |

**Row Count:** ~80  
**Cardinality to fact_sales:** One-to-many

---

### dim_customers

| Column | Data Type | Nullable | Description | Business Rules |
|--------|-----------|----------|-------------|----------------|
| customer_sk | INTEGER | NO | Surrogate key (PK) | Auto-increment |
| customer_id | VARCHAR(10) | NO | Natural business key | Format: C000001–C008000 |
| customer_name | VARCHAR(200) | NO | Customer/company name | Company name for B2B segments |
| segment | VARCHAR(20) | NO | Customer segment | Enterprise, SMB, Consumer, Government |
| city | VARCHAR(100) | YES | Customer city | US cities |
| state | VARCHAR(5) | YES | US state code | 2-letter abbreviation |
| customer_lifetime_value | NUMERIC(14,2) | YES | Estimated CLV ($) | Log-normal distribution by segment |
| is_current | BOOLEAN | YES | Active customer flag | Default TRUE |

**Row Count:** ~8,000

---

### dim_date

| Column | Data Type | Nullable | Description | Business Rules |
|--------|-----------|----------|-------------|----------------|
| date_sk | INTEGER | NO | Surrogate key (PK) | Format: YYYYMMDD |
| full_date | DATE | NO | Calendar date | Unique, conformed dimension |
| year | INTEGER | NO | Calendar year | 2023–2026 |
| quarter | INTEGER | NO | Calendar quarter | 1–4 |
| month | INTEGER | NO | Calendar month | 1–12 |
| month_name | VARCHAR(20) | NO | Month name | January–December |
| day_of_month | INTEGER | NO | Day of month | 1–31 |
| day_of_week | INTEGER | NO | Day of week | 0=Sunday (PostgreSQL DOW) |
| day_name | VARCHAR(20) | NO | Day name | Sunday–Saturday |
| week_of_year | INTEGER | NO | ISO week number | 1–53 |
| is_weekend | BOOLEAN | NO | Weekend flag | Saturday/Sunday |
| is_holiday_season | BOOLEAN | NO | Q4 holiday flag | November + December |
| fiscal_year | INTEGER | NO | Fiscal year (Jul-Jun) | Offset from calendar |
| fiscal_quarter | INTEGER | NO | Fiscal quarter | Q1=Jul-Sep |

**Row Count:** ~1,461 (2023-01-01 to 2026-12-31)

---

## Fact Table

### fact_sales

| Column | Data Type | Nullable | Description | Business Rules |
|--------|-----------|----------|-------------|----------------|
| sales_sk | BIGINT | NO | Surrogate key (PK) | Auto-increment |
| sales_id | VARCHAR(10) | NO | Natural business key | Format: S0000001, unique |
| date_sk | INTEGER | NO | FK → dim_date | Transaction date |
| product_sk | INTEGER | NO | FK → dim_products | Product sold |
| rep_sk | INTEGER | NO | FK → dim_sales_reps | Sales representative |
| customer_sk | INTEGER | NO | FK → dim_customers | Purchasing customer |
| quantity | INTEGER | NO | Units sold | Must be > 0 |
| discount_percent | NUMERIC(5,2) | NO | Discount applied (%) | Range: 0–45% |
| sales_channel | VARCHAR(30) | NO | Order channel | Online, Retail Store, Partner, Direct Sales, Marketplace |
| payment_method | VARCHAR(30) | NO | Payment type | Credit Card, Debit Card, PayPal, etc. |
| shipping_cost | NUMERIC(10,2) | NO | Shipping charge ($) | Correlated with quantity & channel |

**Row Count:** 120,000+  
**Grain:** One row per line-item transaction

### Calculated Measures (not stored — computed in views/DAX)

| Measure | Formula |
|---------|---------|
| Gross Revenue | unit_price × quantity |
| Net Revenue | gross_revenue × (1 − discount_percent / 100) |
| Total Cost | unit_cost × quantity |
| Gross Profit | net_revenue − total_cost − shipping_cost |
| Net Profit Margin % | gross_profit / net_revenue × 100 |
| Average Order Value | total net_revenue / distinct order count |

---

## Relationships

```
dim_date.date_sk       ──1:M──► fact_sales.date_sk
dim_products.product_sk ──1:M──► fact_sales.product_sk
dim_sales_reps.rep_sk   ──1:M──► fact_sales.rep_sk
dim_customers.customer_sk ──1:M──► fact_sales.customer_sk
```

**Referential Integrity:** All FK constraints enforced at load time. Orphan records rejected by ETL.

---

## Data Quality Rules

| Rule | Validation |
|------|------------|
| FK integrity | 100% match on product_id, rep_id, customer_id |
| Positive quantity | CHECK constraint quantity > 0 |
| Valid region | CHECK region IN ('North','South','East','West') |
| Discount range | Application-level: 0–45% |
| Cost < Price | Enforced at generation; validated at load |
| No future dates | sale_date ≤ CURRENT_DATE |

---

## Source-to-Target Mapping (CSV → Warehouse)

| CSV Column | Target Table.Column | Transformation |
|------------|---------------------|----------------|
| ProductID | dim_products.product_id | Direct map |
| Date | fact_sales.date_sk | TO_CHAR(date, 'YYYYMMDD')::INT |
| RepID | dim_sales_reps.rep_id → rep_sk | Lookup surrogate key |
| CustomerID | dim_customers.customer_id → customer_sk | Lookup surrogate key |
| Discount_Percent | fact_sales.discount_percent | Direct map |
