# Power BI .pbix Build Guide
## Step-by-Step Instructions (Power BI Desktop)

Estimated time: **2–3 hours** for a portfolio-quality dashboard.

---

## Prerequisites

- [Power BI Desktop](https://powerbi.microsoft.com/desktop/) (latest version)
- Generated CSV files in `data/raw/` (run `python src/data_generation/generate_synthetic_data.py` first)
- This repo cloned locally

---

## Phase 1: Create the File & Load Data (30 min)

### Step 1 — New report
1. Open **Power BI Desktop**
2. **File → Save As** → `Sales_Revenue_Intelligence.pbix` inside `powerbi/` folder

### Step 2 — Disable auto date/time
1. **File → Options → CURRENT FILE → Data Load**
2. Uncheck **Auto date/time for date/time columns**
3. Click **OK**

This prevents Power BI from creating hidden date hierarchies that conflict with `dim_date`.

### Step 3 — Import CSV files
**Option A — GUI (fastest for beginners):**
1. **Home → Get Data → Text/CSV**
2. Import these files from `data/raw/`:
   - `fact_sales.csv`
   - `dim_products.csv`
   - `dim_sales_reps.csv`
   - `dim_customers.csv`
3. For each file: click **Transform Data**, verify types, then **Close & Apply**

**Option B — Power Query scripts (recommended):**
1. **Home → Transform Data** (opens Power Query Editor)
2. **Home → New Source → Blank Query → Advanced Editor**
3. Paste each query from `powerbi/power_query/load_transformations.pq` as separate queries
4. **Update the file paths** in `File.Contents(...)` to match your local folder
5. Rename queries: `fact_sales`, `dim_products`, `dim_sales_reps`, `dim_customers`, `dim_date`, `UserRegionMapping`

### Step 4 — Create dim_date (if not using M script)
1. In Power Query: **New Source → Blank Query**
2. Paste the `dim_date` query from `load_transformations.pq`
3. Confirm `DateSK` column is integer (YYYYMMDD format)

### Step 5 — Add DateSK to fact_sales
In Power Query, add a custom column to `fact_sales`:

```powerquery
DateSK = Number.From(Date.ToText([Date], "yyyyMMdd"))
```

Set type to **Whole Number**.

### Step 6 — Import RLS bridge table
Import `powerbi/rls/UserRegionMapping.csv` as query `UserRegionMapping`.

---

## Phase 2: Data Model (20 min)

### Step 7 — Open Model view
Click the **Model** icon (left sidebar, third icon).

### Step 8 — Create relationships

| From (1) | To (*) | Column | Cardinality | Cross-filter |
|----------|--------|--------|-------------|--------------|
| dim_date | fact_sales | DateSK | One-to-many | Single |
| dim_products | fact_sales | ProductID | One-to-many | Single |
| dim_sales_reps | fact_sales | RepID | One-to-many | Single |
| dim_customers | fact_sales | CustomerID | One-to-many | Single |

**How to create:** Drag `ProductID` from `dim_products` onto `ProductID` in `fact_sales`. Repeat for each pair.

### Step 9 — Mark dim_date as date table
1. Select `dim_date` table
2. **Table tools → Mark as date table**
3. Date column: `FullDate`

### Step 10 — Hide technical columns
Right-click → **Hide in report view** for:
- All `DateSK` columns (keep `FullDate` visible on dim_date)
- Any surrogate keys if added later

### Step 11 — Set data categories (for map visual)
- `dim_customers[State]` → **Data category: State or Province**
- `dim_customers[City]` → **Data category: City**

---

## Phase 3: DAX Measures (30 min)

### Step 12 — Create a measures table (best practice)
1. **Modeling → New Table**
2. Formula: `Metrics = ROW("Placeholder", BLANK())`
3. Delete the placeholder column; keep empty `Metrics` table for all measures

### Step 13 — Add measures
1. Select `Metrics` table → **Modeling → New Measure**
2. Copy measures from `powerbi/dax/measures.dax` one at a time

**Minimum measures to add first (build visuals faster):**

| Measure | Used on |
|---------|---------|
| Total Revenue | All pages |
| Gross Profit | Executive, Product |
| Net Profit Margin % | Executive |
| Average Order Value | Executive, Customer |
| YoY Growth % | Executive |
| MoM Growth % | Forecasting |
| Rolling 3-Month Revenue | Executive, Forecasting |
| Sales vs Target % | Regional, Rep |
| Revenue Rank | Rep Performance |
| Customer Retention Rate | Customer Insights |
| Dynamic Report Title | Page titles |

**Important:** Ensure relationship paths work. If `UnitPrice` is on `dim_products`, measures using `RELATED(dim_products[UnitPrice])` require the product relationship to be active.

### Step 14 — Add calculated columns (optional, on fact_sales)
If measures feel slow, add these as **calculated columns** on `fact_sales` via Power Query instead:

| Column | DAX (if using calculated column) |
|--------|----------------------------------|
| NetRevenue | `RELATED(dim_products[UnitPrice]) * fact_sales[Quantity] * (1 - fact_sales[Discount_Percent]/100)` |
| GrossProfit | `[NetRevenue] - RELATED(dim_products[UnitCost]) * fact_sales[Quantity] - fact_sales[Shipping_Cost]` |

Then simplify measures to `SUM(fact_sales[NetRevenue])`.

---

## Phase 4: Build Pages (60–90 min)

### Step 15 — Apply theme
1. **View → Themes → Browse for themes**
2. Or manually set: dark header `#1B3A4B`, accent `#E67E22`, font Segoe UI

### Step 16 — Add report-level slicers
Create a **Sync slicers** panel on every page:
- `dim_date[FullDate]` — Between (date range)
- `dim_sales_reps[Region]` — Dropdown, multi-select
- `dim_products[Category]` — Dropdown
- `fact_sales[Sales_Channel]` — Dropdown
- `dim_customers[Segment]` — Dropdown

**View → Sync slicers** → sync all five across all pages.

---

### Page 1: Executive Overview

| # | Visual | Fields |
|---|--------|--------|
| 1 | Card ×5 | Total Revenue, Gross Profit, Net Profit Margin %, Average Order Value, YoY Growth % |
| 2 | Line chart | X: dim_date[YearMonth], Y: Total Revenue, Rolling 3-Month Revenue |
| 3 | Donut chart | Legend: dim_products[Category], Values: Total Revenue |
| 4 | Waterfall | Category: use Gross Revenue, Total Discount Amount, Total Cost, Gross Profit |
| 5 | Filled map | Location: dim_customers[State], Size/Color: Total Revenue |
| 6 | Matrix | Rows: dim_products[ProductName], Values: Total Revenue, Gross Profit, Net Profit Margin % |
| 7 | Text box | Dynamic value: `[Dynamic Report Title]` |

**Conditional formatting on YoY card:** Green if > 0, red if < 0.

---

### Page 2: Regional Sales Analysis

| # | Visual | Fields |
|---|--------|--------|
| 1 | Matrix (heatmap) | Rows: Region, Columns: dim_date[MonthName], Values: Total Revenue, Sales vs Target % |
| 2 | Clustered bar | Axis: Region, Values: Total Revenue, Gross Profit |
| 3 | Card | Underperforming Region Flag (use region measure) |
| 4 | Table | Region, Total Revenue, Sales vs Target %, Revenue Rank |

**Drill-through setup:**
1. Create hidden page **Region Detail**
2. Add drill-through field: `dim_sales_reps[Region]`
3. On bar chart: enable **Drill through → Region Detail**

---

### Page 3: Sales Rep Performance

| # | Visual | Fields |
|---|--------|--------|
| 1 | Matrix | RepName, Region, Total Revenue, Monthly Target (sum), Sales vs Target %, Revenue Rank |
| 2 | Scatter | X: Total Orders, Y: Total Revenue, Size: Gross Profit, Legend: Region |
| 3 | Decomposition tree | Analyze: Total Revenue, Explain by: Region → RepName → Category |
| 4 | Gauge | Value: Sales vs Target % (filtered to one rep via slicer) |

**Top N filter:** On matrix, Filters → RepName → Top N → Top 20 by Total Revenue.

---

### Page 4: Product Profitability

| # | Visual | Fields |
|---|--------|--------|
| 1 | Treemap | Group: Category → SubCategory, Values: Gross Profit |
| 2 | Line + column combo | Pareto: ProductName by Gross Profit + Cumulative Profit % line |
| 3 | Table | ProductName, Category, Total Quantity, Total Revenue, Gross Profit, Net Profit Margin % |
| 4 | Waterfall | Category-level Gross Profit contribution |

---

### Page 5: Customer Insights

| # | Visual | Fields |
|---|--------|--------|
| 1 | Donut | Segment, Total Revenue |
| 2 | Matrix | Segment, Unique Customers, Average Order Value, Customer Retention Rate, avg CLV |
| 3 | Bar chart | State (top 15), Unique Customers |
| 4 | Line chart | YearMonth, Customer Retention Rate |
| 5 | Cards | Unique Customers, New Customers, Retained Customers |

---

### Page 6: Revenue Forecasting

| # | Visual | Fields |
|---|--------|--------|
| 1 | Line chart | dim_date[FullDate], Total Revenue — enable **Analytics → Forecast** (6 periods, 95% CI) |
| 2 | Area chart | YearMonth, Rolling 3-Month Revenue |
| 3 | Cards | Revenue Trend, MoM Growth % |
| 4 | Scatter | X: Avg Discount %, Y: Total Revenue, Size: Total Orders |
| 5 | Matrix | Category × Month, Total Revenue, MoM Growth % |

---

## Phase 5: Advanced Features (30 min)

### Step 17 — Bookmarks
1. Set filters for **YTD View** (current year only) → **View → Bookmarks → Add**
2. Repeat for **Q4 Focus** (months 10–12) and **High Discount Alert** (Discount_Percent > 20%)
3. Insert bookmark navigator: **Insert → Buttons → Navigator → Bookmark navigator**

### Step 18 — Row-Level Security
1. **Modeling → Manage Roles → Create**
2. Role: `Regional Manager`
   - Filter on `dim_sales_reps`: `[Region] = LOOKUPVALUE(UserRegionMapping[Region], UserRegionMapping[Email], USERPRINCIPALNAME())`
3. Role: `Executive` — no filters
4. **Modeling → View as** → test each role

See `powerbi/rls/row_level_security.dax` for full role definitions.

### Step 19 — Dynamic titles
Insert text box → field value → `[Dynamic Report Title]` measure on each page header.

### Step 20 — Tooltips
1. Create page **Product Tooltip** (small canvas, 320×240)
2. Add product KPIs: Revenue, Margin, Discount
3. On treemap: **Format → Tooltip → Type: Report page → Product Tooltip**

### Step 21 — Mobile layout (optional)
**View → Mobile layout** → arrange KPI cards and one chart per page for portfolio bonus points.

---

## Phase 6: Publish & Portfolio (15 min)

### Step 22 — Save and export screenshots
1. Save `.pbix` to `powerbi/Sales_Revenue_Intelligence.pbix`
2. Export key pages: **File → Export → Export to PDF** or use Screenshot tool
3. Save PNGs to `docs/screenshots/` for README

### Step 23 — Publish to Power BI Service (optional)
1. **Home → Publish** → select workspace
2. Configure RLS: **Security → Manage Roles** → assign users to roles
3. Get embeddable link for portfolio

---

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Measures return blank | Check relationships are active; verify `dim_date` is marked as date table |
| YoY/MoM blank for some months | Expected for first month/year — no prior period exists |
| Map shows no data | Set State data category; use "Filled map" not "Map" |
| Slow refresh | Switch large calculated columns to Power Query; reduce fact columns |
| RELATED() errors | Ensure row context is in fact table; use measures not calculated columns across tables |
| RLS shows all data | Test with **View as**; verify UserRegionMapping emails match test account |

---

## Checklist Before Portfolio Submission

- [ ] All 6 pages built with consistent theme
- [ ] 12+ DAX measures working
- [ ] Sync slicers across pages
- [ ] At least 2 bookmarks
- [ ] Drill-through page configured
- [ ] RLS roles defined and tested
- [ ] Dynamic title on Executive page
- [ ] `.pbix` saved in `powerbi/` folder
- [ ] Screenshots added to README

---

## File Reference

| Asset | Path |
|-------|------|
| Power Query M | `powerbi/power_query/load_transformations.pq` |
| DAX measures | `powerbi/dax/measures.dax` |
| RLS definitions | `powerbi/rls/row_level_security.dax` |
| Dashboard wireframes | `powerbi/dashboard_specification.md` |
| Sample RLS users | `powerbi/rls/UserRegionMapping.csv` |
