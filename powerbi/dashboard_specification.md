# Power BI Dashboard Specification
## Sales Performance Optimization & Revenue Intelligence Platform

---

## Data Model

### Relationships (Star Schema)

```
dim_date[DateSK] 1──* fact_sales[DateSK]
dim_products[ProductSK] 1──* fact_sales[ProductSK]
dim_sales_reps[RepSK] 1──* fact_sales[RepSK]
dim_customers[CustomerSK] 1──* fact_sales[CustomerSK]
```

### Import Mode
- **Recommended:** Import mode for portfolio/demo (fast visuals, full DAX)
- **Production:** DirectQuery to PostgreSQL `vw_sales_enriched` view

### Calculated Columns (in Power Query or DAX)

| Column | Table | Formula |
|--------|-------|---------|
| NetRevenue | fact_sales | UnitPrice × Quantity × (1 - Discount/100) |
| GrossProfit | fact_sales | NetRevenue - (UnitCost × Quantity) - ShippingCost |

---

## Page 1: Executive Overview

### Layout
```
┌─────────────────────────────────────────────────────────────┐
│  [Logo]  Sales Performance Dashboard    [Date Slicer]       │
├──────────┬──────────┬──────────┬──────────┬─────────────────┤
│ KPI Card │ KPI Card │ KPI Card │ KPI Card │ KPI Card        │
│ Revenue  │ Gross    │ Net Margin│ AOV     │ YoY Growth %    │
│          │ Profit   │ %         │         │                 │
├──────────┴──────────┴──────────┴──────────┴─────────────────┤
│  Line Chart: Revenue Trend (MoM)     │  Donut: Category Mix │
├──────────────────────────────────────┼──────────────────────┤
│  Waterfall: Revenue Bridge           │  Map: Regional Sales│
│  (Gross → Discount → Net → Profit)   │                     │
├──────────────────────────────────────┴──────────────────────┤
│  Matrix: Top 10 Products by Revenue & Margin                │
└─────────────────────────────────────────────────────────────┘
```

### Visuals & Features
| Visual | Fields | Features |
|--------|--------|----------|
| KPI Cards | Total Revenue, Gross Profit, Net Profit Margin %, AOV, YoY Growth % | Conditional formatting: green/red thresholds |
| Line Chart | dim_date[MonthName], Total Revenue, Rolling 3-Month Revenue | Forecast analytics line (built-in) |
| Donut | dim_products[Category], Total Revenue | Show % of total |
| Waterfall | Gross Revenue, Total Discount Amount, Total Cost, Gross Profit | Breakdown chart |
| Map | dim_customers[State], Total Revenue | Filled map, data colors |
| Matrix | ProductName, Category, Revenue, Gross Profit, Margin % | Conditional formatting on margin |

### Bookmarks
- **"YTD View"** — Filter dim_date to current year
- **"Q4 Focus"** — Filter months 10-12
- **"High Discount Alert"** — Filter Discount_Percent > 20%

### Dynamic Title
- Measure: `Dynamic Report Title`

---

## Page 2: Regional Sales Analysis

### Visuals
| Visual | Type | Purpose |
|--------|------|---------|
| Slicer | Region (multi-select) | Cross-filter all visuals |
| Matrix | Region × Month × Revenue, Target, Sales vs Target % | Heatmap conditional formatting |
| Clustered Bar | Region, Total Revenue, Gross Profit | Side-by-side comparison |
| Heatmap (Matrix) | Region (rows) × Month (cols) × Revenue | Color saturation |
| Card | Underperforming Region Flag | Alert KPI |
| Drill-through | → Region Detail page | Right-click any region bar |

### Drill-Through Page: Region Detail
- Filters: Region (hidden slicer, passed from source page)
- Visuals: Rep performance table, product mix, customer segment breakdown

### Hierarchy
- Region → State → City (via dim_customers join)

---

## Page 3: Sales Rep Performance

### Visuals
| Visual | Type | Fields |
|--------|------|--------|
| Slicer | Experience_Level, Region | Filters |
| Matrix | RepName, Region, Revenue, Target, Sales vs Target %, Revenue Rank | Top N filter = 20 |
| Scatter | X: Total Orders, Y: Total Revenue, Size: Gross Profit, Legend: Region | Identify outliers |
| Decomposition Tree | Total Revenue → Region → RepName → Category | Root cause analysis |
| Gauge | Sales vs Target % (selected rep) | Single rep drill-down |

### Conditional Formatting
- Sales vs Target %: Red < 90%, Yellow 90-100%, Green > 100%

---

## Page 4: Product Profitability

### Visuals
| Visual | Type | Purpose |
|--------|------|---------|
| Treemap | Category → SubCategory, Gross Profit | Size = profit |
| Pareto Chart | ProductName, Cumulative Profit % | 80/20 line at 80% |
| Table | ProductName, Units, Revenue, Cost, Margin %, Pareto Class | Export-ready |
| Waterfall | Category contribution to total profit | |
| Slicer | Category, Supplier | |

### Tooltip Page: Product Detail
- Trigger: Hover on any product in treemap
- Shows: discount distribution, channel mix, monthly trend sparkline

---

## Page 5: Customer Insights

### Visuals
| Visual | Type | Fields |
|--------|------|--------|
| Donut | Segment, Total Revenue | |
| Funnel | Segment → Orders → Revenue | |
| Matrix | Segment, Unique Customers, AOV, Retention Rate, CLV | |
| Bar | State, Unique Customers | Top 15 states |
| Line | Month, Customer Retention Rate | Trend |
| Card | New Customers, Retained Customers | |

### Dynamic Tooltip
- Custom tooltip page showing customer segment KPIs on hover

---

## Page 6: Revenue Forecasting

### Visuals
| Visual | Type | Configuration |
|--------|------|-----------------|
| Line + Forecast | dim_date[FullDate], Total Revenue | Analytics → Forecast ON, Seasonality 12 |
| Area Chart | Rolling 3-Month Revenue | Trend smoothing |
| Card | Revenue Trend, Forecast Revenue (Simple) | DAX measures |
| Matrix | Category × Month, Revenue, MoM Growth % | |
| Scatter | Discount %, Revenue, Size: Orders | Discount optimization insight |

### Bookmarks
- **"Optimistic"** — Show forecast upper bound
- **"Conservative"** — Show forecast lower bound
- **"Actuals Only"** — Hide forecast line

---

## Global Features

### Slicers (Report-level sync)
- Date Range (dim_date[FullDate])
- Region (dim_sales_reps[Region])
- Category (dim_products[Category])
- Sales Channel (fact_sales[Sales_Channel])
- Segment (dim_customers[Segment])

### Theme
- Corporate dark header (#1B3A4B), accent (#E67E22)
- Font: Segoe UI
- Data colors: sequential blue palette

### Row-Level Security
- See `powerbi/rls/row_level_security.dax`
- Roles: Executive, Regional Manager, Sales Rep, Finance Analyst

### Performance Tips
- Disable auto date/time on import
- Use integer keys for relationships
- Hide surrogate keys from report view
- Aggregate fact table if rows exceed 1M (group by day/product/rep)

---

## Setup Instructions

1. **Import Data:** Get Data → Text/CSV → load all 4 CSV files from `data/raw/`
2. **Create dim_date:** Power Query script or import from PostgreSQL
3. **Relationships:** Model view → create star schema per diagram above
4. **Measures:** Paste from `powerbi/dax/measures.dax`
5. **RLS:** Modeling → Manage Roles → apply filters from RLS file
6. **Build pages** following layouts above
7. **Publish** to Power BI Service for sharing
