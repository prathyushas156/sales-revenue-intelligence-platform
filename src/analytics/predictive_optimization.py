"""
Predictive Analytics & Optimization Layer
Sales Revenue Intelligence Platform

Modules:
- Sales forecasting (Prophet-style decomposition via statsmodels)
- Trend analysis
- Seasonal insights
- Discount optimization recommendations
- High-risk underperforming region detection
"""

from __future__ import annotations

import json
import warnings
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import seaborn as sns
from sklearn.ensemble import IsolationForest

warnings.filterwarnings("ignore", category=FutureWarning)

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

DATA_DIR = Path(__file__).resolve().parents[2] / "data" / "raw"
OUTPUT_DIR = Path(__file__).resolve().parents[2] / "outputs" / "analytics"
FORECAST_PERIODS = 6  # months ahead


def load_data(data_dir: Path = DATA_DIR) -> tuple[pd.DataFrame, ...]:
    """Load dimension and fact tables."""
    fact = pd.read_csv(data_dir / "fact_sales.csv", parse_dates=["Date"])
    products = pd.read_csv(data_dir / "dim_products.csv", parse_dates=["LaunchDate"])
    reps = pd.read_csv(data_dir / "dim_sales_reps.csv", parse_dates=["JoiningDate"])
    customers = pd.read_csv(data_dir / "dim_customers.csv")
    return fact, products, reps, customers


def enrich_sales(fact: pd.DataFrame, products: pd.DataFrame, reps: pd.DataFrame) -> pd.DataFrame:
    """Join fact with dimensions and compute revenue metrics."""
    df = fact.merge(products, on="ProductID", how="left")
    df = df.merge(reps[["RepID", "Region", "RepName"]], on="RepID", how="left")
    df["GrossRevenue"] = df["UnitPrice"] * df["Quantity"]
    df["NetRevenue"] = df["GrossRevenue"] * (1 - df["Discount_Percent"] / 100)
    df["TotalCost"] = df["UnitCost"] * df["Quantity"]
    df["GrossProfit"] = df["NetRevenue"] - df["TotalCost"] - df["Shipping_Cost"]
    df["YearMonth"] = df["Date"].dt.to_period("M")
    return df


# ---------------------------------------------------------------------------
# 1. Sales Forecasting
# ---------------------------------------------------------------------------

def forecast_sales(df: pd.DataFrame, periods: int = FORECAST_PERIODS) -> pd.DataFrame:
    """
    Generate monthly revenue forecast using Holt-Winters exponential smoothing.
    Falls back to linear trend if insufficient seasonal data.
    """
    monthly = (
        df.groupby("YearMonth")["NetRevenue"]
        .sum()
        .reset_index()
    )
    monthly["YearMonth"] = monthly["YearMonth"].dt.to_timestamp()
    monthly = monthly.set_index("YearMonth").asfreq("MS", fill_value=0)

    try:
        from statsmodels.tsa.holtwinters import ExponentialSmoothing

        if len(monthly) >= 24:
            model = ExponentialSmoothing(
                monthly["NetRevenue"],
                seasonal_periods=12,
                trend="add",
                seasonal="add",
            )
        else:
            model = ExponentialSmoothing(
                monthly["NetRevenue"],
                trend="add",
                seasonal=None,
            )
        fitted = model.fit(optimized=True)
        forecast = fitted.forecast(periods)
    except Exception:
        # Simple linear extrapolation fallback
        x = np.arange(len(monthly))
        y = monthly["NetRevenue"].values
        coeffs = np.polyfit(x, y, 1)
        future_x = np.arange(len(monthly), len(monthly) + periods)
        forecast_values = np.polyval(coeffs, future_x)
        last_date = monthly.index[-1]
        forecast_index = pd.date_range(
            start=last_date + pd.DateOffset(months=1),
            periods=periods,
            freq="MS",
        )
        forecast = pd.Series(forecast_values, index=forecast_index)

    forecast_df = pd.DataFrame({
        "ForecastDate": forecast.index,
        "ForecastRevenue": forecast.values.round(2),
        "Type": "Forecast",
    })

    historical_df = pd.DataFrame({
        "ForecastDate": monthly.index,
        "ForecastRevenue": monthly["NetRevenue"].values,
        "Type": "Actual",
    })

    return pd.concat([historical_df, forecast_df], ignore_index=True)


# ---------------------------------------------------------------------------
# 2. Trend Analysis
# ---------------------------------------------------------------------------

def analyze_trends(df: pd.DataFrame) -> dict:
    """Compute overall and category-level trends."""
    monthly = df.groupby("YearMonth").agg(
        Revenue=("NetRevenue", "sum"),
        Orders=("SalesID", "count"),
        AvgDiscount=("Discount_Percent", "mean"),
    ).reset_index()

    monthly["YearMonth"] = monthly["YearMonth"].astype(str)
    monthly["MoM_Growth"] = monthly["Revenue"].pct_change() * 100

    # Linear trend slope
    x = np.arange(len(monthly))
    revenue_slope = np.polyfit(x, monthly["Revenue"], 1)[0]

    category_monthly = (
        df.groupby(["YearMonth", "Category"])["NetRevenue"]
        .sum()
        .unstack(fill_value=0)
    )
    category_trends = {}
    for cat in category_monthly.columns:
        cat_values = category_monthly[cat].values
        if len(cat_values) > 1:
            category_trends[cat] = {
                "slope": float(np.polyfit(np.arange(len(cat_values)), cat_values, 1)[0]),
                "latest_revenue": float(cat_values[-1]),
                "growth_direction": "Up" if np.polyfit(np.arange(len(cat_values)), cat_values, 1)[0] > 0 else "Down",
            }

    return {
        "overall_monthly_slope": float(revenue_slope),
        "overall_trend": "Growing" if revenue_slope > 0 else "Declining",
        "latest_mom_growth_pct": float(monthly["MoM_Growth"].iloc[-1]) if len(monthly) > 1 else None,
        "category_trends": category_trends,
        "monthly_summary": monthly.tail(12).to_dict(orient="records"),
    }


# ---------------------------------------------------------------------------
# 3. Seasonal Insights
# ---------------------------------------------------------------------------

def seasonal_insights(df: pd.DataFrame) -> dict:
    """Identify seasonal patterns by month and quarter."""
    df = df.copy()
    df["Month"] = df["Date"].dt.month
    df["Quarter"] = df["Date"].dt.quarter

    monthly_avg = df.groupby("Month")["NetRevenue"].mean()
    quarterly_avg = df.groupby("Quarter")["NetRevenue"].mean()

    peak_month = int(monthly_avg.idxmax())
    trough_month = int(monthly_avg.idxmin())
    month_names = ["", "Jan", "Feb", "Mar", "Apr", "May", "Jun",
                   "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    seasonal_index = (monthly_avg / monthly_avg.mean() * 100).round(1)

    return {
        "peak_month": month_names[peak_month],
        "trough_month": month_names[trough_month],
        "peak_to_trough_ratio": round(float(monthly_avg.max() / monthly_avg.min()), 2),
        "seasonal_index_by_month": {month_names[i]: float(seasonal_index[i]) for i in range(1, 13)},
        "quarterly_avg_revenue": {f"Q{q}": float(quarterly_avg[q]) for q in quarterly_avg.index},
        "recommendation": (
            f"Peak demand in {month_names[peak_month]} — increase inventory and staffing. "
            f"Plan promotions for {month_names[trough_month]} to lift trough-period sales."
        ),
    }


# ---------------------------------------------------------------------------
# 4. Discount Optimization
# ---------------------------------------------------------------------------

def discount_optimization(df: pd.DataFrame) -> pd.DataFrame:
    """
    Analyze discount bands and recommend optimal discount ranges
    that maximize profit while maintaining volume.
    """
    df = df.copy()
    bins = [-0.1, 0, 5, 10, 15, 20, 25, 30, 100]
    labels = ["0%", "1-5%", "6-10%", "11-15%", "16-20%", "21-25%", "26-30%", "30%+"]
    df["DiscountBand"] = pd.cut(df["Discount_Percent"], bins=bins, labels=labels)

    analysis = df.groupby("DiscountBand", observed=True).agg(
        Orders=("SalesID", "count"),
        TotalRevenue=("NetRevenue", "sum"),
        TotalProfit=("GrossProfit", "sum"),
        AvgOrderValue=("NetRevenue", "mean"),
        MarginPct=("GrossProfit", lambda x: (x.sum() / df.loc[x.index, "NetRevenue"].sum() * 100)),
    ).reset_index()

    analysis["ProfitPerOrder"] = analysis["TotalProfit"] / analysis["Orders"]
    analysis["Recommendation"] = analysis.apply(_discount_recommendation, axis=1)
    return analysis.round(2)


def _discount_recommendation(row: pd.Series) -> str:
    if row["MarginPct"] > 30 and row["Orders"] > 1000:
        return "OPTIMAL — maintain current discount level"
    if row["MarginPct"] < 15 and row["Orders"] > 500:
        return "REDUCE — discounts eroding margin without sufficient volume lift"
    if row["MarginPct"] > 25 and row["Orders"] < 500:
        return "INCREASE SLIGHTLY — room to drive volume with moderate discount bump"
    return "MONITOR — evaluate on case-by-case basis"


# ---------------------------------------------------------------------------
# 5. Underperforming Region Detection
# ---------------------------------------------------------------------------

def detect_underperforming_regions(df: pd.DataFrame) -> pd.DataFrame:
    """
    Flag regions using statistical benchmarks and Isolation Forest anomaly detection.
    """
    region_metrics = df.groupby("Region").agg(
        TotalRevenue=("NetRevenue", "sum"),
        TotalProfit=("GrossProfit", "sum"),
        Orders=("SalesID", "count"),
        UniqueCustomers=("CustomerID", "nunique"),
        AvgDiscount=("Discount_Percent", "mean"),
        AvgOrderValue=("NetRevenue", "mean"),
    ).reset_index()

    region_metrics["MarginPct"] = (
        region_metrics["TotalProfit"] / region_metrics["TotalRevenue"] * 100
    ).round(2)

    # Benchmark comparison
    avg_revenue = region_metrics["TotalRevenue"].mean()
    std_revenue = region_metrics["TotalRevenue"].std()

    region_metrics["PctVsBenchmark"] = (
        (region_metrics["TotalRevenue"] - avg_revenue) / avg_revenue * 100
    ).round(2)

    region_metrics["RiskStatus"] = region_metrics["PctVsBenchmark"].apply(
        lambda x: "HIGH RISK" if x < -20 else ("UNDERPERFORMING" if x < 0 else "ON TRACK")
    )

    # Anomaly detection on multivariate features
    features = region_metrics[
        ["TotalRevenue", "TotalProfit", "Orders", "AvgDiscount", "MarginPct"]
    ].values
    if len(features) >= 3:
        iso = IsolationForest(contamination=0.25, random_state=42)
        region_metrics["AnomalyScore"] = iso.fit_predict(features)
        region_metrics["IsAnomaly"] = region_metrics["AnomalyScore"] == -1
    else:
        region_metrics["IsAnomaly"] = False

    region_metrics["ActionRequired"] = region_metrics.apply(
        lambda r: _region_action(r), axis=1
    )

    return region_metrics.sort_values("TotalRevenue")


def _region_action(row: pd.Series) -> str:
    if row["RiskStatus"] == "HIGH RISK":
        return "Immediate review: reassign top reps, launch targeted promotions, audit discount policy"
    if row["RiskStatus"] == "UNDERPERFORMING":
        return "Increase coaching, review pipeline, compare channel mix vs top regions"
    if row.get("IsAnomaly") and row["AvgDiscount"] > 15:
        return "High discount dependency detected — optimize pricing strategy"
    return "Continue monitoring"


# ---------------------------------------------------------------------------
# Visualization & Report Generation
# ---------------------------------------------------------------------------

def generate_charts(
    df: pd.DataFrame,
    forecast: pd.DataFrame,
    region_report: pd.DataFrame,
    output_dir: Path,
) -> None:
    """Generate portfolio-ready analytics charts."""
    output_dir.mkdir(parents=True, exist_ok=True)
    sns.set_theme(style="whitegrid", palette="muted")

    # Revenue forecast chart
    fig, ax = plt.subplots(figsize=(12, 5))
    actual = forecast[forecast["Type"] == "Actual"]
    fcst = forecast[forecast["Type"] == "Forecast"]
    ax.plot(actual["ForecastDate"], actual["ForecastRevenue"], label="Actual", linewidth=2)
    ax.plot(fcst["ForecastDate"], fcst["ForecastRevenue"], label="Forecast", linewidth=2, linestyle="--")
    ax.set_title("Monthly Revenue Forecast", fontsize=14, fontweight="bold")
    ax.set_xlabel("Date")
    ax.set_ylabel("Revenue ($)")
    ax.legend()
    fig.tight_layout()
    fig.savefig(output_dir / "revenue_forecast.png", dpi=150)
    plt.close()

    # Regional performance
    fig, ax = plt.subplots(figsize=(10, 5))
    colors = region_report["RiskStatus"].map({
        "HIGH RISK": "#e74c3c", "UNDERPERFORMING": "#f39c12", "ON TRACK": "#27ae60"
    })
    ax.barh(region_report["Region"], region_report["TotalRevenue"], color=colors)
    ax.set_title("Regional Revenue Performance", fontsize=14, fontweight="bold")
    ax.set_xlabel("Total Revenue ($)")
    fig.tight_layout()
    fig.savefig(output_dir / "regional_performance.png", dpi=150)
    plt.close()

    # Seasonal heatmap
    df_copy = df.copy()
    df_copy["Year"] = df_copy["Date"].dt.year
    df_copy["Month"] = df_copy["Date"].dt.month
    pivot = df_copy.pivot_table(values="NetRevenue", index="Month", columns="Year", aggfunc="sum")
    fig, ax = plt.subplots(figsize=(10, 6))
    sns.heatmap(pivot / 1e6, annot=True, fmt=".1f", cmap="YlOrRd", ax=ax)
    ax.set_title("Seasonal Revenue Heatmap ($M)", fontsize=14, fontweight="bold")
    fig.tight_layout()
    fig.savefig(output_dir / "seasonal_heatmap.png", dpi=150)
    plt.close()


def run_full_analysis(data_dir: Path = DATA_DIR, output_dir: Path = OUTPUT_DIR) -> dict:
    """Execute complete predictive and optimization pipeline."""
    print("Loading data...")
    fact, products, reps, customers = load_data(data_dir)
    df = enrich_sales(fact, products, reps)

    print("Running sales forecast...")
    forecast = forecast_sales(df)

    print("Analyzing trends...")
    trends = analyze_trends(df)

    print("Extracting seasonal insights...")
    seasonal = seasonal_insights(df)

    print("Optimizing discounts...")
    discount_rec = discount_optimization(df)

    print("Detecting underperforming regions...")
    region_report = detect_underperforming_regions(df)

    print("Generating charts...")
    generate_charts(df, forecast, region_report, output_dir)

    report = {
        "forecast_summary": forecast[forecast["Type"] == "Forecast"].to_dict(orient="records"),
        "trends": trends,
        "seasonal_insights": seasonal,
        "discount_recommendations": discount_rec.to_dict(orient="records"),
        "region_risk_report": region_report.to_dict(orient="records"),
    }

    report_path = output_dir / "analytics_report.json"
    output_dir.mkdir(parents=True, exist_ok=True)
    with open(report_path, "w") as f:
        json.dump(report, f, indent=2, default=str)

    discount_rec.to_csv(output_dir / "discount_optimization.csv", index=False)
    region_report.to_csv(output_dir / "region_risk_report.csv", index=False)
    forecast.to_csv(output_dir / "revenue_forecast.csv", index=False)

    print(f"\nAnalysis complete. Outputs saved to {output_dir}")
    return report


if __name__ == "__main__":
    run_full_analysis()
