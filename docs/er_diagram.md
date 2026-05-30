# Entity-Relationship Diagram
## Sales Revenue Intelligence Platform — Star Schema

---

## Visual ER Diagram (Mermaid)

```mermaid
erDiagram
    DIM_DATE {
        int date_sk PK "YYYYMMDD"
        date full_date UK
        int year
        int quarter
        int month
        varchar month_name
        boolean is_weekend
        boolean is_holiday_season
        int fiscal_year
        int fiscal_quarter
    }

    DIM_PRODUCTS {
        int product_sk PK
        varchar product_id UK "Natural Key"
        varchar product_name
        varchar category
        varchar sub_category
        numeric unit_cost
        numeric unit_price
        varchar supplier
        date launch_date
        boolean is_current
    }

    DIM_SALES_REPS {
        int rep_sk PK
        varchar rep_id UK "Natural Key"
        varchar rep_name
        varchar region "North|South|East|West"
        varchar experience_level
        numeric monthly_target_sales
        date joining_date
    }

    DIM_CUSTOMERS {
        int customer_sk PK
        varchar customer_id UK "Natural Key"
        varchar customer_name
        varchar segment
        varchar city
        varchar state
        numeric customer_lifetime_value
    }

    FACT_SALES {
        bigint sales_sk PK
        varchar sales_id UK "Natural Key"
        int date_sk FK
        int product_sk FK
        int rep_sk FK
        int customer_sk FK
        int quantity
        numeric discount_percent
        varchar sales_channel
        varchar payment_method
        numeric shipping_cost
    }

    DIM_DATE ||--o{ FACT_SALES : "date_sk"
    DIM_PRODUCTS ||--o{ FACT_SALES : "product_sk"
    DIM_SALES_REPS ||--o{ FACT_SALES : "rep_sk"
    DIM_CUSTOMERS ||--o{ FACT_SALES : "customer_sk"
```

---

## Relationship Summary

| Relationship | Cardinality | Join Key | Description |
|-------------|-------------|----------|-------------|
| dim_date → fact_sales | 1:N | date_sk | Each transaction occurs on one date |
| dim_products → fact_sales | 1:N | product_sk | Each transaction sells one product |
| dim_sales_reps → fact_sales | 1:N | rep_sk | Each transaction attributed to one rep |
| dim_customers → fact_sales | 1:N | customer_sk | Each transaction has one customer |

**No direct dimension-to-dimension relationships** — classic star schema pattern. Cross-dimensional analysis (e.g., Region × Segment) flows through the fact table.

---

## ASCII Star Schema

```
                         ┌─────────────────┐
                         │   dim_products  │
                         │─────────────────│
                         │ PK product_sk   │
                         │    product_id   │
                         │    category     │
                         │    unit_price   │
                         │    unit_cost    │
                         └────────┬────────┘
                                  │
                                  │ product_sk
                                  │
┌─────────────────┐      ┌───────▼─────────┐      ┌─────────────────┐
│   dim_date      │      │   fact_sales    │      │  dim_sales_reps │
│─────────────────│      │─────────────────│      │─────────────────│
│ PK date_sk      │◄─────│ PK sales_sk     │─────►│ PK rep_sk       │
│    full_date    │      │ FK date_sk      │      │    rep_id       │
│    year/quarter │      │ FK product_sk   │      │    region       │
│    is_holiday   │      │ FK rep_sk       │      │    target_sales │
└─────────────────┘      │ FK customer_sk  │      └─────────────────┘
                         │    quantity     │
                         │    discount_pct │
                         │    channel      │
                         │    shipping     │
                         └────────┬────────┘
                                  │
                                  │ customer_sk
                                  │
                         ┌────────▼────────┐
                         │  dim_customers  │
                         │─────────────────│
                         │ PK customer_sk  │
                         │  │    customer_id  │
                         │    segment      │
                         │    city/state   │
                         │    CLV          │
                         └─────────────────┘
```

---

## Key Design Patterns

### Conformed Dimension: dim_date
- Shared across all fact tables (extensible)
- Smart key (YYYYMMDD) eliminates date lookup joins in ETL
- Pre-computed fiscal calendar, holiday flags, weekend indicators

### Degenerate Dimension: sales_id
- Transaction identifier stored in fact table (no separate dim)
- Enables order-level drill-down without additional join

### Role-Playing Dimension: dim_date
- Can serve multiple roles (order_date, ship_date) via views if needed
- Currently single role: transaction date

### Surrogate vs. Natural Keys
- **Surrogate keys (SK):** Used for all joins — integer, immutable, performant
- **Natural keys (ID):** Preserved for traceability to source systems and business user reference

---

## Query Path Examples

### "Revenue by Region and Category"
```
fact_sales → dim_sales_reps (region)
fact_sales → dim_products (category)
Aggregate: SUM(net_revenue) GROUP BY region, category
```

### "YoY Growth by Month"
```
fact_sales → dim_date (year, month)
Window: LAG(revenue, 12) OVER (ORDER BY year, month)
```

### "Top 10 Reps vs Target"
```
fact_sales → dim_sales_reps (rep_name, monthly_target)
Aggregate: SUM(revenue) vs target
Rank: RANK() OVER (ORDER BY revenue DESC)
```

---

## Power BI Model Mapping

| PostgreSQL Table | Power BI Table | Relationship |
|-----------------|----------------|--------------|
| dim_date | dim_date | 1:* → fact_sales[date_sk] |
| dim_products | dim_products | 1:* → fact_sales[product_sk] |
| dim_sales_reps | dim_sales_reps | 1:* → fact_sales[rep_sk] |
| dim_customers | dim_customers | 1:* → fact_sales[customer_sk] |
| fact_sales | fact_sales | Central fact table |
| vw_sales_enriched | (optional import) | Pre-calculated measures |

**Hide from report view:** All surrogate keys (product_sk, rep_sk, etc.)  
**Show to users:** Natural keys, names, categories, regions
