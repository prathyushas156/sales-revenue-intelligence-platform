# GitHub Setup Guide

Step-by-step instructions to publish this project to GitHub for your portfolio.

---

## What Gets Committed

| Included | Excluded (.gitignore) |
|----------|----------------------|
| Python source code | `__pycache__/`, `.venv/` |
| SQL scripts | IDE settings |
| Power BI DAX, M, specs | Optional: large CSVs (see below) |
| Documentation | Analytics output PNGs/JSON |
| Sample RLS CSVs | `.env` secrets |

### Should you commit the CSV data files?

**Recommended for portfolio:** Yes — commit `data/raw/*.csv` so recruiters can clone and open Power BI immediately without running Python.

To include CSVs, the `.gitignore` already allows them (the exclude line is commented out).

To exclude CSVs (smaller repo), uncomment this line in `.gitignore`:
```
# data/raw/*.csv  →  data/raw/*.csv
```

---

## Option A: GitHub Website (No CLI Required)

### Step 1 — Create repository on GitHub
1. Go to [github.com/new](https://github.com/new)
2. Repository name: `sales-revenue-intelligence-platform`
3. Description: `Enterprise sales analytics platform — Python ETL, PostgreSQL star schema, Power BI, forecasting`
4. Visibility: **Public** (for portfolio)
5. Do **NOT** initialize with README (you already have one)
6. Click **Create repository**

### Step 2 — Initialize git locally

Open PowerShell in the project folder:

```powershell
cd "D:\New folder\sales-revenue-intelligence-platform"

git init
git add .
git status
```

Review `git status` — confirm no secrets or unwanted files are staged.

### Step 3 — First commit

```powershell
git commit -m "Initial commit: Sales Revenue Intelligence Platform

End-to-end analytics portfolio project with Python ETL, PostgreSQL star schema,
11 SQL queries, Power BI specs/DAX, and predictive analytics layer."
```

### Step 4 — Connect remote and push

Replace `YOUR_USERNAME` with your GitHub username:

```powershell
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/sales-revenue-intelligence-platform.git
git push -u origin main
```

If prompted, sign in via GitHub browser authentication or Personal Access Token.

---

## Option B: GitHub CLI (after installing `gh`)

Install GitHub CLI: [cli.github.com](https://cli.github.com/)

```powershell
cd "D:\New folder\sales-revenue-intelligence-platform"

git init
git add .
git commit -m "Initial commit: Sales Revenue Intelligence Platform"

gh auth login
gh repo create sales-revenue-intelligence-platform --public --source=. --remote=origin --push
```

---

## Recommended Repository Settings

After pushing, configure on GitHub.com:

### Topics (Settings → General → Topics)
```
power-bi
postgresql
python
data-warehouse
star-schema
dax
sql
data-analytics
business-intelligence
portfolio-project
```

### About section
- **Description:** Enterprise sales analytics platform — Python ETL, PostgreSQL star schema, Power BI dashboard, forecasting
- **Website:** Link to Power BI publish URL or portfolio site (if available)

### Pin the repository
On your GitHub profile → **Customize your pins** → pin this repo.

---

## Add Screenshots to README

After building the Power BI dashboard:

```powershell
mkdir docs\screenshots
# Save PNG exports from Power BI to docs/screenshots/
# e.g. executive_overview.png, regional_analysis.png
```

Then add to `README.md`:

```markdown
## Dashboard Preview

![Executive Overview](docs/screenshots/executive_overview.png)
![Regional Analysis](docs/screenshots/regional_analysis.png)
```

Commit and push:

```powershell
git add docs/screenshots README.md
git commit -m "Add Power BI dashboard screenshots to README"
git push
```

---

## Optional: Include .pbix File

Power BI `.pbix` files are binary but acceptable for portfolio repos.

1. Save report to `powerbi/Sales_Revenue_Intelligence.pbix`
2. Note: files over 50 MB require Git LFS

```powershell
git add powerbi/Sales_Revenue_Intelligence.pbix
git commit -m "Add Power BI report file"
git push
```

If the `.pbix` exceeds 100 MB (unlikely), use Git LFS:

```powershell
git lfs install
git lfs track "*.pbix"
git add .gitattributes
git add powerbi/Sales_Revenue_Intelligence.pbix
git commit -m "Add Power BI report via LFS"
git push
```

---

## Authentication Troubleshooting

| Problem | Solution |
|---------|----------|
| `git push` asks for password | Use a [Personal Access Token](https://github.com/settings/tokens) instead of password |
| `remote origin already exists` | Run `git remote set-url origin https://github.com/YOUR_USERNAME/sales-revenue-intelligence-platform.git` |
| Large file rejected (>100 MB) | Use Git LFS or exclude CSVs from commit |
| `gh` not recognized | Install GitHub CLI or use Option A (website) |

---

## Ongoing Workflow

After making changes:

```powershell
git status
git add .
git commit -m "Describe your change"
git push
```

Good commit message examples:
- `Add Power BI dashboard screenshots`
- `Fix discount optimization edge case in predictive layer`
- `Update DAX measures for YoY calculation`

---

## LinkedIn / Resume Link Format

Once published, use:

```
https://github.com/YOUR_USERNAME/sales-revenue-intelligence-platform
```

Copy project description from `docs/linkedin_description.md`.
