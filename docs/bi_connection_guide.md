# Connecting a BI tool or Python dashboard to FoodWatch

## Option A: connect to PostgreSQL (recommended)
| Setting | Value |
|---|---|
| Host | `localhost` |
| Port | `5432` (check with `SHOW port;` in pgAdmin) |
| Database | `foodwatch` |
| User | `bi_reader` (read-only, created by `database/08_bi_reader.sql`), or `postgres` |
| Password | the password set for that user |

| Tool | Steps |
|---|---|
| **Power BI Desktop** (Windows) | Get Data -> PostgreSQL database -> server `localhost:5432`, database `foodwatch` -> choose tables or views -> Import. If a driver error appears, install the Npgsql provider, or use Option B |
| **Metabase** | Admin -> Databases -> Add database -> PostgreSQL, same settings |
| **Apache Superset** | SQLAlchemy URI `postgresql://bi_reader:PASSWORD@localhost:5432/foodwatch` |
| **Python (Streamlit, Dash)** | `pip install sqlalchemy psycopg2-binary pandas`, then `engine = create_engine("postgresql://bi_reader:PASSWORD@localhost:5432/foodwatch")` and `pd.read_sql("SELECT * FROM vw_bi_monthly_prices", engine)` |

Keep the password in a `.env` file (never in the source code) and provide a `.env.example`.

## Option B: import CSV files (works with any tool, no database needed)
- The 5 original files in `data/raw/` are tidy and ready: `countries`, `commodities`, `markets`, `price_observations`, `global_price_indices`.
- Or use the two flat tables exported by `database/09_export_for_bi.sql`: `bi_price_observations.csv` and `bi_monthly_prices.csv`.

## Model to build in the BI tool (star schema)
Fact table `price_observations` in the center, with one-to-many relationships (single direction, from the dimension to the fact):
- `countries[country_id]` -> `price_observations[country_id]`
- `commodities[commodity_id]` -> `price_observations[commodity_id]`
- `markets[market_id]` -> `price_observations[market_id]`
- `countries[country_id]` -> `markets[country_id]`

`global_price_indices` stays unrelated to the others: use it on its own page, filtered by date.
If you use a flat table (`vw_bi_price_observations` or `vw_bi_monthly_prices`), no relationships are needed.

## Rules to apply in the dashboard
1. Show the currency and unit next to every price, and a visible "synthetic data" notice.
2. Compare countries with `price_usd_per_unit` (or % change), never with local prices.
3. Average over one commodity at a time when showing a price; an average across kg, liter and dozen is not a price.
4. Use `monthly_change_pct` for monthly variation and its standard deviation for volatility.
5. Every KPI shown needs a definition, a calculation and a validation source (SQL result).

## Import validation checklist
Compare the BI tool with these figures (also in `docs/database_structure.md`):

| Check | PostgreSQL | BI tool | OK? |
|---|---|---|---|
| Rows in `price_observations` | 10,000 | | |
| Rows in `countries` / `commodities` / `markets` | 5 / 20 / 10 | | |
| Rows in `global_price_indices` | 250 | | |
| Observations per country | 2,000 each | | |
| Average `price_local`, Algeria | 287.26 | | |
| Average `price_usd_per_unit`, France | 3.24 | | |
| Sum of `price_usd_per_unit` | 23,721.40 | | |
| First and last date | 2022-01-01 / 2026-02-01 | | |
| Relationships (no unmatched rows) | 0 orphans | | |
