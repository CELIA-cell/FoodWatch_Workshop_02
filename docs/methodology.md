# Methodology

1. **Data.** Synthetic teaching dataset (5 CSV files in `data/raw/`), loaded into PostgreSQL 18 with `database/01` to `03`.
2. **Preparation in SQL.** Views aggregate observations to one monthly price per country and commodity (`04_views.sql`), with BI-ready flat tables.
3. **Analysis in SQL.** `06_analytical_queries.sql` computes changes, volatility, comparisons, alerts and a basket proxy with window functions.
4. **Dashboard.** A Streamlit application reads the PostgreSQL views, applies the same KPI definitions (`docs/kpi_definitions.md`) with pandas, and shows five pages: overview, trends, commodities and volatility, countries and markets, affordability.
5. **Validation.** Row counts and checksums (`07_verification.sql`); expected values of every analytical query were checked with an independent calculation.

**Assumptions.** Local-currency prices are compared only within a country; countries are compared with USD prices or indexed series; the basket (11 items, 1 unit each) is a proxy; alert thresholds are illustrative.
**Not claimed.** Results do not measure real inflation, real prices or household affordability.
