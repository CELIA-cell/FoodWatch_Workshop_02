# Data quality report

Checks are in `database/07_verification.sql` (every line must show OK).

| Check | Result |
|---|---|
| Row counts (10,000 / 5 / 20 / 10 / 250) | OK |
| Missing values | None (NOT NULL constraints) |
| Duplicates (market, commodity, month) | None (UNIQUE constraint) |
| Non-positive prices | None (CHECK constraints) |
| Orphan keys, country/market consistency | None (foreign keys, composite foreign key) |
| Unit and currency consistency | OK |
| Coverage | 50 months, 2 observations per country, commodity and month (balanced panel) |
| Mix | 8,000 Retail and 2,000 Wholesale observations |

**Limitations.** The dataset is synthetic and very clean: it contains no missing values, duplicates or outliers, so real-world cleaning steps are not exercised. Exchange rates are fixed and illustrative. Averages across commodities with different units are indicators, not prices. The latest year (2026) covers two months only. There is no household income or expenditure data, so affordability can only be approximated by proxies.
