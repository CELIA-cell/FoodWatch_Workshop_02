# KPI definitions (the same in SQL and in the dashboard)

| KPI | Definition | Where |
|---|---|---|
| Monthly price | Average `price_local` of a country, commodity and month | `vw_monthly_trends` |
| Month-over-month change (MoM) | (price this month / price previous month - 1) x 100 | `vw_bi_monthly_prices.monthly_change_pct` |
| Cumulative change | (last monthly price - first monthly price) / first x 100, per country in local currency, averaged over the countries in scope | Q3, Q4 |
| Volatility | Sample standard deviation of the monthly % changes (percentage points) | Q3, Q4 |
| Annual change (YoY) | Average price of a year / average price of the previous year - 1 (2026 covers 2 months only) | Q5 |
| Price alert | Latest monthly rise above a threshold (default 10 % in the dashboard; 5 % in Q7) | Q7, page 1 |
| USD price per unit | Value provided by the dataset, fixed illustrative exchange rates | Q6, page 4 |
| Basket cost index | Sum of the monthly prices of 11 basic items (1 unit each, local currency), base 100 = first month | Q8, page 5 |
| Food-pressure proxy | Change of the basket cost over the last 12 months | page 5 |
| Price-shock ratio | Share of basket items whose 12-month rise exceeds a threshold (default 5 %) | page 5 |
| Alert level | Red: basket rise above 8 % or ratio at least 40 %. Orange: above 4 % or at least 20 %. Otherwise green (illustrative thresholds) | page 5 |

Rules: never add or compare local-currency prices across countries; compare a price only within the same commodity and unit; every KPI shown in the dashboard has a SQL query as validation source.
