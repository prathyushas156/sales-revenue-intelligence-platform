# Sales Performance Optimization & Revenue Intelligence Platform

[![Python](https://img.shields.io/badge/Python-3.10+-3776AB?logo=python&logoColor=white)](https://python.org)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15+-336791?logo=postgresql&logoColor=white)](https://postgresql.org)
[![Power BI](https://img.shields.io/badge/Power_BI-Dashboard-F2C811?logo=powerbi&logoColor=black)](https://powerbi.microsoft.com)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

> An end-to-end enterprise analytics platform demonstrating data engineering, star schema warehousing, advanced SQL, executive Power BI dashboards, DAX measures, and predictive optimization — built for Data Analyst, BI Analyst, and Analytics Engineer portfolio roles.

---

## Overview

This platform transforms synthetic retail/e-commerce transaction data into actionable business intelligence across six analytical domains: regional performance, sales rep effectiveness, product profitability, customer segmentation, discount optimization, and revenue forecasting.

**Scale:** 120,000+ transactions | 350 products | 80 sales reps | 8,000 customers | 3+ years of history

---

## Architecture

```
Python ETL --> CSV Datasets --> PostgreSQL Star Schema --> SQL Analytics
                                      |
                                      +--> Power BI Dashboards (DAX + RLS)
                                      +--> Predictive Analytics (Python ML)
```

See [Warehouse Architecture](docs/warehouse_architecture.md) and [ER Diagram](docs/er_diagram.md) for detailed design documentation.

---

## Project Structure

```
sales-revenue-intelligence-platform/
├── data/
│   └── raw/                          # Generated CSV datasets
├── src/
│   ├── data_generation/
│   │   └── generate_synthetic_data.py
│   └── analytics/
│       └── predictive_optimization.py
├── sql/
│   ├── ddl/                          # Schema & ETL scripts
│   └── queries/                      # 11 analytics queries
├── powerbi/
│   ├── dax/                          # DAX measures
│   ├── rls/                          # Row-Level Security
│   └── dashboard_specification.md
├── docs/                             # Portfolio documentation
├── outputs/analytics/                # Forecast charts & reports
├── requirements.txt
└── README.md
```

---

## Quick Start

### 1. Clone and Install

```bash
git clone https://github.com/yourusername/sales-revenue-intelligence-platform.git
cd sales-revenue-intelligence-platform
pip install -r requirements.txt
```

### 2. Generate Synthetic Data

```bash
python src/data_generation/generate_synthetic_data.py --rows 120000
```

Output: 4 CSV files in `data/raw/` with validated referential integrity.

### 3. Set Up PostgreSQL Warehouse

```bash
psql -U postgres -d sales_analytics -f sql/ddl/01_create_schema.sql
psql -U postgres -d sales_analytics -f sql/ddl/02_load_data.sql
```

### 4. Run Analytics Queries

```bash
psql -U postgres -d sales_analytics -f sql/queries/business_analytics.sql
```

### 5. Run Predictive Analytics

```bash
python src/analytics/predictive_optimization.py
```

### 6. Build Power BI Dashboard

Follow the full walkthrough: **[Power BI Build Guide](docs/powerbi_build_guide.md)**

Quick version:
1. Import CSVs using [Power Query scripts](powerbi/power_query/load_transformations.pq)
2. Create relationships per [ER diagram](docs/er_diagram.md)
3. Paste DAX measures from [powerbi/dax/measures.dax](powerbi/dax/measures.dax)
4. Configure RLS from [powerbi/rls/row_level_security.dax](powerbi/rls/row_level_security.dax)
5. Build 6 pages per [dashboard specification](powerbi/dashboard_specification.md)
6. Save as `powerbi/Sales_Revenue_Intelligence.pbix`

### 7. Publish to GitHub

Follow: **[GitHub Setup Guide](docs/github_setup.md)** or run:

```powershell
.\scripts\init_github.ps1
```

---

## Key Features

### Data Engineering
- 120K+ realistic transactions with seasonality and regional variation
- Multi-factor discount simulation (channel, segment, volume, promotional)
- Referential integrity validation at generation and load time

### Data Warehouse
- Kimball star schema with surrogate key strategy
- Conformed date dimension with fiscal calendar
- Staging ETL pipeline with performance indexes

### SQL Analytics (11 Queries)
Regional performance, top reps, underperforming regions, product profitability (Pareto), customer segmentation, discount impact, MoM/YoY growth, rolling 3-month trends, category contribution, KPI summary, customer retention.

### Power BI Dashboard (6 Pages)
Executive Overview, Regional Sales, Rep Performance, Product Profitability, Customer Insights, Revenue Forecasting — with KPI cards, heatmaps, waterfall charts, decomposition trees, bookmarks, drill-through, and RLS.

### Predictive Analytics
Holt-Winters forecasting, seasonal insights, discount optimization, and Isolation Forest region risk detection.

---

## Portfolio Resources

| Resource | Location |
|----------|----------|
| Data Dictionary | [docs/data_dictionary.md](docs/data_dictionary.md) |
| Warehouse Architecture | [docs/warehouse_architecture.md](docs/warehouse_architecture.md) |
| ER Diagram | [docs/er_diagram.md](docs/er_diagram.md) |
| Interview Q&A | [docs/interview_qa.md](docs/interview_qa.md) |
| Resume Bullets | [docs/resume_bullets.md](docs/resume_bullets.md) |
| LinkedIn Description | [docs/linkedin_description.md](docs/linkedin_description.md) |
| Power BI Build Guide | [docs/powerbi_build_guide.md](docs/powerbi_build_guide.md) |
| GitHub Setup Guide | [docs/github_setup.md](docs/github_setup.md) |

---

## Tech Stack

Python | pandas | numpy | PostgreSQL | SQL | Power BI | DAX | statsmodels | scikit-learn | matplotlib | seaborn

---

## License

MIT License — free to use for portfolio and learning purposes.
