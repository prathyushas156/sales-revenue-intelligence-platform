"""
Enterprise Synthetic Data Generator
Sales Performance Optimization & Revenue Intelligence Platform

Generates dimension and fact tables with realistic retail/e-commerce patterns:
- Seasonality (Q4 peak, summer dip)
- Regional demand variation
- Discount patterns correlated with channel and segment
- Full referential integrity
"""

from __future__ import annotations

import argparse
import os
from datetime import datetime, timedelta
from pathlib import Path

import numpy as np
import pandas as pd

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

RANDOM_SEED = 42
DEFAULT_FACT_ROWS = 120_000

REGIONS = ["North", "South", "East", "West"]
REGION_WEIGHTS = [0.28, 0.22, 0.26, 0.24]  # demand multipliers applied later

CATEGORIES = {
    "Electronics": ["Laptops", "Smartphones", "Tablets", "Accessories", "Audio"],
    "Apparel": ["Men's Wear", "Women's Wear", "Footwear", "Sportswear", "Kids"],
    "Home & Garden": ["Furniture", "Kitchen", "Decor", "Outdoor", "Appliances"],
    "Sports": ["Fitness", "Outdoor Sports", "Team Sports", "Cycling", "Swimming"],
    "Beauty": ["Skincare", "Makeup", "Haircare", "Fragrance", "Personal Care"],
    "Grocery": ["Beverages", "Snacks", "Pantry", "Frozen", "Organic"],
}

SUPPLIERS = [
    "GlobalTech Supplies", "PrimeSource Inc", "NovaTrade Partners",
    "Apex Distribution", "Summit Wholesale", "BlueRiver Logistics",
    "Vertex Commerce", "Horizon Retail Co",
]

EXPERIENCE_LEVELS = ["Junior", "Mid-Level", "Senior", "Lead"]
EXPERIENCE_WEIGHTS = [0.25, 0.35, 0.30, 0.10]

SEGMENTS = ["Enterprise", "SMB", "Consumer", "Government"]
SEGMENT_WEIGHTS = [0.15, 0.30, 0.45, 0.10]

SALES_CHANNELS = ["Online", "Retail Store", "Partner", "Direct Sales", "Marketplace"]
CHANNEL_WEIGHTS = [0.35, 0.25, 0.15, 0.15, 0.10]

PAYMENT_METHODS = ["Credit Card", "Debit Card", "PayPal", "Bank Transfer", "Cash", "Buy Now Pay Later"]
PAYMENT_WEIGHTS = [0.35, 0.20, 0.15, 0.12, 0.10, 0.08]

STATES_BY_REGION = {
    "North": ["NY", "PA", "IL", "MI", "OH", "MN", "WI"],
    "South": ["TX", "FL", "GA", "NC", "VA", "TN", "LA"],
    "East": ["MA", "NJ", "MD", "CT", "DE", "RI", "NH"],
    "West": ["CA", "WA", "OR", "AZ", "CO", "NV", "UT"],
}

CITIES = {
    "NY": ["New York", "Buffalo", "Rochester"],
    "PA": ["Philadelphia", "Pittsburgh", "Harrisburg"],
    "IL": ["Chicago", "Springfield", "Naperville"],
    "MI": ["Detroit", "Grand Rapids", "Ann Arbor"],
    "OH": ["Columbus", "Cleveland", "Cincinnati"],
    "MN": ["Minneapolis", "St Paul", "Duluth"],
    "WI": ["Milwaukee", "Madison", "Green Bay"],
    "TX": ["Houston", "Dallas", "Austin", "San Antonio"],
    "FL": ["Miami", "Orlando", "Tampa", "Jacksonville"],
    "GA": ["Atlanta", "Savannah", "Augusta"],
    "NC": ["Charlotte", "Raleigh", "Durham"],
    "VA": ["Virginia Beach", "Richmond", "Arlington"],
    "TN": ["Nashville", "Memphis", "Knoxville"],
    "LA": ["New Orleans", "Baton Rouge", "Shreveport"],
    "MA": ["Boston", "Cambridge", "Worcester"],
    "NJ": ["Newark", "Jersey City", "Trenton"],
    "MD": ["Baltimore", "Annapolis", "Frederick"],
    "CT": ["Hartford", "New Haven", "Stamford"],
    "DE": ["Wilmington", "Dover", "Newark"],
    "RI": ["Providence", "Warwick", "Cranston"],
    "NH": ["Manchester", "Nashua", "Concord"],
    "CA": ["Los Angeles", "San Francisco", "San Diego", "Sacramento"],
    "WA": ["Seattle", "Spokane", "Tacoma"],
    "OR": ["Portland", "Eugene", "Salem"],
    "AZ": ["Phoenix", "Tucson", "Mesa"],
    "CO": ["Denver", "Colorado Springs", "Boulder"],
    "NV": ["Las Vegas", "Reno", "Henderson"],
    "UT": ["Salt Lake City", "Provo", "Ogden"],
}

FIRST_NAMES = [
    "James", "Maria", "Robert", "Sarah", "Michael", "Emily", "David", "Jessica",
    "Daniel", "Ashley", "Christopher", "Amanda", "Matthew", "Jennifer", "Andrew",
    "Lisa", "Joshua", "Michelle", "Ryan", "Laura", "Kevin", "Nicole", "Brian",
    "Stephanie", "Jason", "Rachel", "Justin", "Heather", "Brandon", "Melissa",
]

LAST_NAMES = [
    "Smith", "Johnson", "Williams", "Brown", "Jones", "Garcia", "Miller", "Davis",
    "Rodriguez", "Martinez", "Wilson", "Anderson", "Taylor", "Thomas", "Moore",
    "Jackson", "Martin", "Lee", "Thompson", "White", "Harris", "Clark", "Lewis",
    "Walker", "Hall", "Allen", "Young", "King", "Wright", "Scott",
]

COMPANY_PREFIXES = [
    "Acme", "Summit", "Pinnacle", "Horizon", "Vertex", "Nova", "Atlas", "Prime",
    "Global", "Pacific", "Metro", "Sterling", "Cascade", "Meridian", "Apex",
]

COMPANY_SUFFIXES = [
    "Corp", "Industries", "Solutions", "Group", "Enterprises", "Partners",
    "Holdings", "Systems", "Services", "LLC",
]


def _rng(seed: int = RANDOM_SEED) -> np.random.Generator:
    return np.random.default_rng(seed)


def generate_dim_products(n_products: int = 350, seed: int = RANDOM_SEED) -> pd.DataFrame:
    """Generate product dimension with category hierarchy and pricing."""
    rng = _rng(seed)
    rows = []

    category_list = list(CATEGORIES.keys())
    subcategory_map = CATEGORIES

    for i in range(1, n_products + 1):
        category = rng.choice(category_list)
        subcategory = rng.choice(subcategory_map[category])

        # Price bands by category
        price_ranges = {
            "Electronics": (49.99, 2499.99),
            "Apparel": (14.99, 299.99),
            "Home & Garden": (19.99, 1899.99),
            "Sports": (24.99, 899.99),
            "Beauty": (9.99, 199.99),
            "Grocery": (2.99, 89.99),
        }
        low, high = price_ranges[category]
        unit_price = round(rng.uniform(low, high), 2)
        margin_pct = rng.uniform(0.18, 0.55)
        unit_cost = round(unit_price * (1 - margin_pct), 2)

        launch_days_ago = rng.integers(30, 1825)
        launch_date = (datetime(2026, 5, 30) - timedelta(days=int(launch_days_ago))).strftime("%Y-%m-%d")

        product_name = f"{subcategory} {rng.choice(['Pro', 'Elite', 'Standard', 'Plus', 'Max', 'Lite'])} {rng.integers(100, 9999)}"

        rows.append({
            "ProductID": f"P{i:05d}",
            "ProductName": product_name,
            "Category": category,
            "SubCategory": subcategory,
            "UnitCost": unit_cost,
            "UnitPrice": unit_price,
            "Supplier": rng.choice(SUPPLIERS),
            "LaunchDate": launch_date,
        })

    return pd.DataFrame(rows)


def generate_dim_sales_reps(n_reps: int = 80, seed: int = RANDOM_SEED) -> pd.DataFrame:
    """Generate sales rep dimension with regional assignment and targets."""
    rng = _rng(seed + 1)
    rows = []

    for i in range(1, n_reps + 1):
        region = REGIONS[i % len(REGIONS)] if i <= len(REGIONS) else rng.choice(REGIONS, p=REGION_WEIGHTS)
        experience = rng.choice(EXPERIENCE_LEVELS, p=EXPERIENCE_WEIGHTS)

        target_map = {"Junior": (80000, 120000), "Mid-Level": (120000, 180000),
                      "Senior": (180000, 250000), "Lead": (250000, 350000)}
        low, high = target_map[experience]
        monthly_target = round(rng.uniform(low, high), 2)

        joining_days_ago = rng.integers(90, 2555)
        joining_date = (datetime(2026, 5, 30) - timedelta(days=int(joining_days_ago))).strftime("%Y-%m-%d")

        first = rng.choice(FIRST_NAMES)
        last = rng.choice(LAST_NAMES)

        rows.append({
            "RepID": f"R{i:04d}",
            "RepName": f"{first} {last}",
            "Region": region,
            "Experience_Level": experience,
            "Monthly_Target_Sales": monthly_target,
            "JoiningDate": joining_date,
        })

    return pd.DataFrame(rows)


def generate_dim_customers(n_customers: int = 8000, seed: int = RANDOM_SEED) -> pd.DataFrame:
    """Generate customer dimension with segment and geographic distribution."""
    rng = _rng(seed + 2)
    rows = []

    all_states = []
    for region, states in STATES_BY_REGION.items():
        for state in states:
            all_states.append((region, state))

    for i in range(1, n_customers + 1):
        region, state = all_states[i % len(all_states)] if i <= len(all_states) else all_states[rng.integers(0, len(all_states))]
        city = rng.choice(CITIES[state])
        segment = rng.choice(SEGMENTS, p=SEGMENT_WEIGHTS)

        clv_base = {"Enterprise": (50000, 500000), "SMB": (10000, 100000),
                    "Consumer": (500, 15000), "Government": (25000, 200000)}
        low, high = clv_base[segment]
        clv = round(rng.lognormal(np.log((low + high) / 2), 0.5), 2)
        clv = max(low * 0.5, min(clv, high * 1.5))

        if segment in ("Enterprise", "Government"):
            name = f"{rng.choice(COMPANY_PREFIXES)} {rng.choice(COMPANY_SUFFIXES)}"
        else:
            name = f"{rng.choice(FIRST_NAMES)} {rng.choice(LAST_NAMES)}"

        rows.append({
            "CustomerID": f"C{i:06d}",
            "CustomerName": name,
            "Segment": segment,
            "City": city,
            "State": state,
            "CustomerLifetimeValue": clv,
        })

    return pd.DataFrame(rows)


def _seasonality_multiplier(dates: pd.Series) -> np.ndarray:
    """Return multipliers: Q4 peak, summer dip, holiday spikes."""
    months = dates.dt.month.values
    multipliers = np.ones(len(months), dtype=float)

    # Q4 holiday season boost
    multipliers[np.isin(months, [11, 12])] *= 1.45
    multipliers[np.isin(months, [10])] *= 1.15

    # Summer dip (Jun-Aug)
    multipliers[np.isin(months, [6, 7, 8])] *= 0.82

    # Spring recovery
    multipliers[np.isin(months, [3, 4, 5])] *= 1.08

    # January post-holiday slowdown
    multipliers[months == 1] *= 0.88

    return multipliers


def _regional_multiplier(regions: np.ndarray) -> np.ndarray:
    """Regional demand variation."""
    region_map = {"North": 1.12, "South": 1.05, "East": 1.18, "West": 1.08}
    return np.array([region_map.get(r, 1.0) for r in regions])


def _discount_percent(
    rng: np.random.Generator,
    n: int,
    channels: np.ndarray,
    segments: np.ndarray,
    quantities: np.ndarray,
) -> np.ndarray:
    """Realistic discount patterns: bulk, channel, segment driven."""
    base = rng.uniform(0, 5, n)

    # Channel discounts
    channel_disc = np.where(channels == "Partner", rng.uniform(8, 20, n), 0)
    channel_disc = np.where(channels == "Marketplace", rng.uniform(5, 15, n), channel_disc)
    channel_disc = np.where(channels == "Direct Sales", rng.uniform(3, 12, n), channel_disc)

    # Segment discounts
    seg_disc = np.where(segments == "Enterprise", rng.uniform(10, 25, n), 0)
    seg_disc = np.where(segments == "Government", rng.uniform(8, 18, n), seg_disc)
    seg_disc = np.where(segments == "SMB", rng.uniform(3, 10, n), seg_disc)

    # Bulk quantity discounts
    bulk_disc = np.where(quantities >= 50, rng.uniform(15, 30, n), 0)
    bulk_disc = np.where((quantities >= 20) & (quantities < 50), rng.uniform(8, 15, n), bulk_disc)
    bulk_disc = np.where((quantities >= 10) & (quantities < 20), rng.uniform(3, 8, n), bulk_disc)

    # Promotional spikes (~8% of transactions)
    promo_mask = rng.random(n) < 0.08
    promo_disc = np.where(promo_mask, rng.uniform(20, 40, n), 0)

    total = base + channel_disc + seg_disc + bulk_disc + promo_disc
    return np.clip(np.round(total, 1), 0, 45)


def generate_fact_sales(
    dim_products: pd.DataFrame,
    dim_sales_reps: pd.DataFrame,
    dim_customers: pd.DataFrame,
    n_rows: int = DEFAULT_FACT_ROWS,
    seed: int = RANDOM_SEED,
) -> pd.DataFrame:
    """Generate fact sales with seasonality, regional variation, and discounts."""
    rng = _rng(seed + 3)

    product_ids = dim_products["ProductID"].values
    product_prices = dict(zip(dim_products["ProductID"], dim_products["UnitPrice"]))
    product_categories = dict(zip(dim_products["ProductID"], dim_products["Category"]))

    rep_ids = dim_sales_reps["RepID"].values
    rep_regions = dict(zip(dim_sales_reps["RepID"], dim_sales_reps["Region"]))

    customer_ids = dim_customers["CustomerID"].values
    customer_segments = dict(zip(dim_customers["CustomerID"], dim_customers["Segment"]))
    customer_states = dict(zip(dim_customers["CustomerID"], dim_customers["State"]))

    # Date range: 3 years of history
    start_date = datetime(2023, 1, 1)
    end_date = datetime(2026, 5, 30)
    date_range_days = (end_date - start_date).days

    # Weighted random date selection with seasonality bias
    raw_dates = [start_date + timedelta(days=int(rng.integers(0, date_range_days))) for _ in range(n_rows)]
    dates = pd.Series(raw_dates)
    seasonality = _seasonality_multiplier(dates)

    # Resample dates weighted by seasonality (accept/reject sampling)
    accepted_dates = []
    while len(accepted_dates) < n_rows:
        candidate = start_date + timedelta(days=int(rng.integers(0, date_range_days)))
        month = candidate.month
        prob = 1.0
        if month in (11, 12):
            prob = 1.45
        elif month in (6, 7, 8):
            prob = 0.82
        elif month == 1:
            prob = 0.88
        if rng.random() < prob / 1.45:
            accepted_dates.append(candidate)
    dates = pd.Series(accepted_dates[:n_rows])

    # Assign entities
    selected_products = rng.choice(product_ids, n_rows)
    selected_reps = rng.choice(rep_ids, n_rows)
    selected_customers = rng.choice(customer_ids, n_rows, replace=True)

    # Category-driven quantity
    quantities = np.zeros(n_rows, dtype=int)
    for cat, mult in [("Electronics", 1), ("Grocery", 3), ("Apparel", 2), ("Beauty", 2)]:
        mask = np.array([product_categories[p] == cat for p in selected_products])
        quantities[mask] = rng.integers(1, 5 * mult, mask.sum())

    remaining = ~np.isin([product_categories[p] for p in selected_products],
                         ["Electronics", "Grocery", "Apparel", "Beauty"])
    quantities[remaining] = rng.integers(1, 8, remaining.sum())

    channels = rng.choice(SALES_CHANNELS, n_rows, p=CHANNEL_WEIGHTS)
    payments = rng.choice(PAYMENT_METHODS, n_rows, p=PAYMENT_WEIGHTS)

    segments = np.array([customer_segments[c] for c in selected_customers])
    discounts = _discount_percent(rng, n_rows, channels, segments, quantities)

    # Shipping cost correlated with quantity and channel
    shipping = np.round(rng.uniform(3.99, 12.99, n_rows) + quantities * rng.uniform(0.5, 2.0, n_rows), 2)
    shipping = np.where(channels == "Online", shipping * 1.3, shipping)
    shipping = np.where(channels == "Retail Store", shipping * 0.2, shipping)

    rows = []
    for i in range(n_rows):
        rows.append({
            "SalesID": f"S{i + 1:07d}",
            "Date": dates.iloc[i].strftime("%Y-%m-%d"),
            "ProductID": selected_products[i],
            "RepID": selected_reps[i],
            "CustomerID": selected_customers[i],
            "Quantity": int(quantities[i]),
            "Discount_Percent": float(discounts[i]),
            "Sales_Channel": channels[i],
            "Payment_Method": payments[i],
            "Shipping_Cost": float(shipping[i]),
        })

    return pd.DataFrame(rows)


def validate_referential_integrity(
    fact: pd.DataFrame,
    dim_products: pd.DataFrame,
    dim_sales_reps: pd.DataFrame,
    dim_customers: pd.DataFrame,
) -> dict:
    """Validate FK relationships and return summary stats."""
    product_set = set(dim_products["ProductID"])
    rep_set = set(dim_sales_reps["RepID"])
    customer_set = set(dim_customers["CustomerID"])

    orphan_products = fact[~fact["ProductID"].isin(product_set)]
    orphan_reps = fact[~fact["RepID"].isin(rep_set)]
    orphan_customers = fact[~fact["CustomerID"].isin(customer_set)]

    return {
        "fact_rows": len(fact),
        "dim_products": len(dim_products),
        "dim_sales_reps": len(dim_sales_reps),
        "dim_customers": len(dim_customers),
        "orphan_products": len(orphan_products),
        "orphan_reps": len(orphan_reps),
        "orphan_customers": len(orphan_customers),
        "integrity_ok": (
            len(orphan_products) == 0 and len(orphan_reps) == 0 and len(orphan_customers) == 0
        ),
    }


def export_datasets(output_dir: Path, fact_rows: int = DEFAULT_FACT_ROWS, seed: int = RANDOM_SEED) -> dict:
    """Generate all datasets and export to CSV."""
    output_dir.mkdir(parents=True, exist_ok=True)

    print("Generating dim_products...")
    dim_products = generate_dim_products(seed=seed)

    print("Generating dim_sales_reps...")
    dim_sales_reps = generate_dim_sales_reps(seed=seed)

    print("Generating dim_customers...")
    dim_customers = generate_dim_customers(seed=seed)

    print(f"Generating fact_sales ({fact_rows:,} rows)...")
    fact_sales = generate_fact_sales(dim_products, dim_sales_reps, dim_customers, n_rows=fact_rows, seed=seed)

    validation = validate_referential_integrity(fact_sales, dim_products, dim_sales_reps, dim_customers)
    print(f"\nValidation: {validation}")

    dim_products.to_csv(output_dir / "dim_products.csv", index=False)
    dim_sales_reps.to_csv(output_dir / "dim_sales_reps.csv", index=False)
    dim_customers.to_csv(output_dir / "dim_customers.csv", index=False)
    fact_sales.to_csv(output_dir / "fact_sales.csv", index=False)

    print(f"\nExported to {output_dir}")
    return validation


def main():
    parser = argparse.ArgumentParser(description="Generate synthetic sales datasets")
    parser.add_argument("--rows", type=int, default=DEFAULT_FACT_ROWS, help="Number of fact rows")
    parser.add_argument("--seed", type=int, default=RANDOM_SEED, help="Random seed")
    parser.add_argument(
        "--output",
        type=str,
        default=None,
        help="Output directory (default: data/raw/)",
    )
    args = parser.parse_args()

    base_dir = Path(__file__).resolve().parents[2]
    output_dir = Path(args.output) if args.output else base_dir / "data" / "raw"

    export_datasets(output_dir, fact_rows=args.rows, seed=args.seed)


if __name__ == "__main__":
    main()
