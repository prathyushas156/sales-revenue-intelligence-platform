# Interview Questions & Answers
## Sales Revenue Intelligence Platform

---

## Data Engineering & SQL

### Q1: Why did you choose a star schema over a snowflake schema?

**A:** Star schema is optimal for this use case because:
- **Query simplicity:** BI analysts write fewer joins (fact → dimension directly)
- **Power BI performance:** Import mode benefits from denormalized dimensions
- **Read-heavy workload:** Analytics queries dominate; normalization overhead isn't justified
- **Dimension size:** Our dimensions are small (350 products, 80 reps) — storage savings from snowflaking are negligible

I'd choose snowflake if dimensions were very large with heavy update patterns, or if we needed to enforce strict normalization for operational consistency.

---

### Q2: Explain your surrogate key strategy.

**A:** Every dimension and fact table has an auto-increment integer surrogate key (SK) separate from the natural business key (ID). Benefits:
1. **Join performance:** Integer joins are faster than string joins
2. **SCD support:** If a product_id changes in the source, we create a new dimension row with a new SK without breaking historical facts
3. **Source independence:** The warehouse isn't tied to source system key formats

For dim_date, I used a smart key (YYYYMMDD integer) which is both human-readable and performant — no separate lookup needed during ETL.

---

### Q3: Walk me through how you calculated YoY growth in SQL.

**A:** I used a CTE to aggregate monthly revenue, then applied the LAG window function with an offset of 12 to get the same month from the prior year:

```sql
LAG(revenue, 12) OVER (ORDER BY year, month) AS prev_year_revenue
```

Then calculated growth as `(current - prior) / prior * 100`. This pattern works because the data is aggregated at a consistent monthly grain with no gaps. In production, I'd use a date spine to handle missing months.

---

### Q4: How do you handle referential integrity in your ETL?

**A:** Three layers:
1. **Generation:** Python validates all FK references before CSV export
2. **Staging:** Load to staging tables first, run validation queries counting orphans
3. **Load:** INSERT with JOIN lookups — only records matching all dimension keys are inserted. Orphan records go to a rejection log table for investigation.

---

### Q5: What indexes would you add for a 10M row fact table?

**A:**
- **Partition by date** (monthly or yearly) — partition pruning eliminates full scans
- **Composite index on (date_sk, product_sk)** — category trend queries
- **Composite index on (date_sk, rep_sk)** — rep performance queries
- **BRIN index on date_sk** — efficient for time-series data sorted by date
- **Materialized views** for monthly aggregates refreshed nightly

---

## Power BI & DAX

### Q6: Explain the difference between CALCULATE and CALCULATETABLE.

**A:**
- **CALCULATE** modifies filter context and evaluates a scalar expression (measure)
- **CALCULATETABLE** modifies filter context and returns a table

Example: `[Total Revenue] = SUMX(fact_sales, ...)` uses CALCULATE implicitly when wrapped. For retention, I use CALCULATETABLE to get the set of prior-period customers, then COUNTROWS on the INTERSECT with current customers.

---

### Q7: How does Row-Level Security work in your project?

**A:** I defined roles (Regional Manager, Sales Rep, Executive) with DAX filters on dimension tables. When a Regional Manager logs in, the filter `dim_sales_reps[Region] = LOOKUPVALUE(UserRegionMapping[Region], ...)` restricts all visuals to their region automatically. The bridge table maps email → region. Executives have no filters applied.

---

### Q8: How would you implement Pareto analysis in DAX?

**A:** I rank products by gross profit, compute a running total using SUMX with FILTER, and divide by total profit to get cumulative percentage. Products where cumulative profit ≤ 80% are classified as "A" items (top contributors). This identifies the vital few products driving most profit.

---

## Analytics & Business

### Q9: How did you simulate realistic discount patterns?

**A:** Discounts are multi-factor:
- **Channel:** Partner/Marketplace channels get 8–20% base discounts
- **Segment:** Enterprise/Government get 10–25% (contract pricing)
- **Volume:** Bulk orders (50+ units) get 15–30%
- **Promotional:** ~8% of transactions get random 20–40% flash discounts
- All capped at 45% to prevent unrealistic erosion

This creates a realistic correlation between discount depth and order characteristics.

---

### Q10: How do you detect underperforming regions?

**A:** Two approaches combined:
1. **Statistical benchmark:** Compare each region's revenue to the mean ± standard deviation. Regions below mean − 1σ are "HIGH RISK"
2. **Anomaly detection:** Isolation Forest on multivariate features (revenue, profit, orders, discount rate, margin). Flags regions with unusual patterns even if absolute revenue isn't the lowest.

This catches regions that look OK on revenue but have unsustainably high discount rates.

---

### Q11: What KPIs would you show to a CEO vs. a Sales Manager?

**A:**

| CEO (Executive Overview) | Sales Manager (Rep Performance) |
|--------------------------|--------------------------------|
| Total Revenue, YoY Growth | Individual rep vs. target % |
| Gross Profit Margin | Rep ranking and revenue share |
| Revenue by Region (contribution %) | Pipeline by stage |
| Category mix trends | Discount usage by rep |
| Customer retention rate | Coaching opportunities (underperformers) |
| Forecast vs. actual | Experience level performance comparison |

Same data, different grain and context.

---

## Architecture & Best Practices

### Q12: How would you scale this to real-time analytics?

**A:**
1. **Streaming ingestion:** Kafka/Kinesis for transaction events
2. **Micro-batch ETL:** Process every 5 minutes into staging
3. **Hybrid BI:** DirectQuery for today's data, Import for historical
4. **Aggregate tables:** Pre-compute hourly/daily rollups
5. **Change Data Capture:** Track dimension changes for SCD Type 2

---

### Q13: What data quality checks would you implement?

**A:**
- **Completeness:** No null FKs, no orphan records
- **Validity:** Discount 0–45%, quantity > 0, valid region values
- **Consistency:** unit_cost < unit_price across all products
- **Timeliness:** No future-dated transactions
- **Uniqueness:** No duplicate sales_id
- **Referential:** All FKs resolve to dimension rows

I'd implement these as dbt tests or Great Expectations suites run on every ETL cycle.

---

### Q14: Why Python for data generation instead of SQL?

**A:** Python (pandas/numpy) gives fine-grained control over:
- Complex probability distributions (log-normal CLV, seasonal weighting)
- Multi-factor correlations (discount depends on channel AND segment AND quantity)
- Reproducibility via random seeds
- Validation before export

SQL `generate_series` works for simple cases, but correlated random patterns are much cleaner in Python.

---

### Q15: How would you explain this project in 30 seconds?

**A:** "I built an end-to-end sales analytics platform — generated 120K realistic transactions with Python, modeled a star schema in PostgreSQL with 11 production SQL queries covering regional performance, profitability, and growth analysis, designed a 6-page Power BI executive dashboard with 15+ DAX measures and row-level security, and added a predictive layer for forecasting and discount optimization. It demonstrates the full analytics stack from raw data to business insights."
