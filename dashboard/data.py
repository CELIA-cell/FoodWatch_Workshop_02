"""Data layer. DEFAULT: PostgreSQL (database `foodwatch`, views of database/04_views.sql).
CSV files are used ONLY if FOODWATCH_SOURCE=csv. Connection settings are read from dashboard/.env, ./.env or backend/.env
(DATABASE_URL, or DB_HOST / DB_PORT / DB_NAME / DB_USER / DB_PASSWORD)."""
import os
from functools import lru_cache
from pathlib import Path
import pandas as pd
from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw"
for _p in (ROOT / "dashboard" / ".env", ROOT / ".env", ROOT / "backend" / ".env"):
    if _p.exists():
        load_dotenv(_p, override=False)
NUM = ["avg_price_local", "avg_price_usd_per_unit", "monthly_change_pct"]


def use_csv():
    return os.getenv("FOODWATCH_SOURCE", "postgres").lower() == "csv"


@lru_cache(maxsize=1)
def _engine():
    if use_csv():
        return None
    from sqlalchemy import create_engine
    from sqlalchemy.engine import URL
    url = os.getenv("DATABASE_URL")
    if url:
        if url.startswith("postgresql://"):
            url = url.replace("postgresql://", "postgresql+psycopg2://", 1)
    elif os.getenv("DB_PASSWORD"):
        url = URL.create("postgresql+psycopg2", username=os.getenv("DB_USER", "postgres"), password=os.getenv("DB_PASSWORD"),
                         host=os.getenv("DB_HOST", "localhost"), port=int(os.getenv("DB_PORT", "5432")), database=os.getenv("DB_NAME", "foodwatch"))
    else:
        raise RuntimeError("No database settings found. Create dashboard/.env with DATABASE_URL=postgresql://postgres:PASSWORD@localhost:5432/foodwatch")
    return create_engine(url, pool_pre_ping=True)


def source_name():
    if use_csv():
        return "CSV files (data/raw)"
    u = _engine().url
    return f"PostgreSQL · {u.database}@{u.host}"


def db_status():
    """Live row counts read from PostgreSQL (proof that the dashboard uses the database)."""
    from sqlalchemy import text
    names = ["price_observations", "countries", "markets", "commodities", "global_price_indices", "vw_bi_monthly_prices", "vw_bi_price_observations"]
    with _engine().connect() as c:
        return {t: int(c.execute(text(f"SELECT count(*) FROM {t}")).scalar()) for t in names}


def load_monthly():
    """One row per country x commodity x month (same columns as view vw_bi_monthly_prices)."""
    eng = _engine()
    if eng is not None:
        m = pd.read_sql("SELECT * FROM vw_bi_monthly_prices", eng)
        m["month_date"] = pd.to_datetime(m["month_date"])
        for c in NUM:
            m[c] = m[c].astype(float)
        return m.sort_values(["country_id", "commodity_id", "month_date"])
    p = pd.read_csv(RAW / "price_observations.csv", parse_dates=["observation_date"])
    c = pd.read_csv(RAW / "countries.csv")
    k = pd.read_csv(RAW / "commodities.csv")
    p["month_date"] = p["observation_date"].dt.to_period("M").dt.to_timestamp()
    m = p.groupby(["country_id", "commodity_id", "month_date"], as_index=False).agg(
        avg_price_local=("price_local", "mean"), avg_price_usd_per_unit=("price_usd_per_unit", "mean"))
    m = m.merge(c[["country_id", "country_name", "currency_code"]], on="country_id")
    m = m.merge(k[["commodity_id", "commodity_name", "category", "unit"]], on="commodity_id")
    m = m.sort_values(["country_id", "commodity_id", "month_date"])
    m["monthly_change_pct"] = m.groupby(["country_id", "commodity_id"])["avg_price_local"].pct_change() * 100
    return m


def load_indices():
    eng = _engine()
    if eng is not None:
        g = pd.read_sql("SELECT observation_date, food_group, index_value FROM global_price_indices", eng)
        g["index_value"] = g["index_value"].astype(float)
    else:
        g = pd.read_csv(RAW / "global_price_indices.csv")[["observation_date", "food_group", "index_value"]]
    g["observation_date"] = pd.to_datetime(g["observation_date"])
    return g.sort_values(["observation_date", "food_group"])


def commodity_stats(m):
    """% change and volatility per commodity (definitions of docs/database_structure.md).
    Computed per country in local currency, then averaged over the countries in scope."""
    m = m.sort_values(["country_id", "commodity_id", "month_date"]).copy()
    key = ["country_id", "commodity_id"]
    m["ret"] = m.groupby(key)["avg_price_local"].pct_change() * 100
    s = m.groupby(key + ["commodity_name", "category"], as_index=False).agg(
        first=("avg_price_local", "first"), last=("avg_price_local", "last"), volatility=("ret", "std"))
    s["pct_change"] = (s["last"] / s["first"] - 1) * 100
    return s.groupby(["commodity_id", "commodity_name", "category"], as_index=False)[["pct_change", "volatility"]].mean()


# ---------------------------------------------------------------- extra helpers (pure pandas)
def load_obs():
    """One row per observation, with names (same columns as view vw_bi_price_observations)."""
    eng = _engine()
    if eng is not None:
        o = pd.read_sql("SELECT observation_date, country_name, market_name, commodity_name, category, unit, "
                        "price_local, price_usd_per_unit FROM vw_bi_price_observations", eng)
        for c in ["price_local", "price_usd_per_unit"]:
            o[c] = o[c].astype(float)
    else:
        p = pd.read_csv(RAW / "price_observations.csv")
        o = (p.merge(pd.read_csv(RAW / "countries.csv")[["country_id", "country_name"]], on="country_id")
              .merge(pd.read_csv(RAW / "markets.csv")[["market_id", "market_name"]], on="market_id")
              .merge(pd.read_csv(RAW / "commodities.csv")[["commodity_id", "commodity_name", "category"]], on="commodity_id"))
    o["observation_date"] = pd.to_datetime(o["observation_date"])
    o["month_date"] = o["observation_date"].dt.to_period("M").dt.to_timestamp()
    return o


def last_month_changes(m):
    """Month-over-month % change of the latest month, per commodity (mean over countries, local currency)."""
    last = m["month_date"].max()
    return (m[m["month_date"] == last].groupby(["commodity_name", "category"], as_index=False)["monthly_change_pct"]
            .mean().rename(columns={"monthly_change_pct": "mom_pct"}))


def change_over(m, months=12):
    """% change between the latest month and `months` earlier, per country and commodity (local currency)."""
    last = m["month_date"].max()
    a = m[m["month_date"] == last].set_index(["country_name", "commodity_name"])["avg_price_local"]
    b = m[m["month_date"] == last - pd.DateOffset(months=months)].set_index(["country_name", "commodity_name"])["avg_price_local"]
    return ((a / b - 1) * 100).dropna().rename("pct").reset_index()


def yoy_matrix(m):
    """Annual mean price change vs previous year, per commodity x year (mean over countries)."""
    y = m.assign(year=m["month_date"].dt.year).groupby(["country_name", "commodity_name", "year"], as_index=False)["avg_price_local"].mean()
    y["yoy"] = y.sort_values("year").groupby(["country_name", "commodity_name"])["avg_price_local"].pct_change() * 100
    return y.dropna(subset=["yoy"]).groupby(["commodity_name", "year"])["yoy"].mean().unstack("year")


def basket_index(m, items):
    """Cost of a basket (1 unit of each item, local currency) per country, indexed to 100 at the first month."""
    b = m[m["commodity_name"].isin(items)].groupby(["country_name", "month_date"], as_index=False)["avg_price_local"].sum()
    b["index"] = b.groupby("country_name")["avg_price_local"].transform(lambda s: s / s.iloc[0] * 100)
    return b


FAO_GROUP = {"Cereals": "Cereals", "Dairy": "Dairy", "Meat": "Meat", "Oils": "Vegetable oils", "Other essentials": "Sugar"}
