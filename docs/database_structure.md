# FoodWatch database structure

PostgreSQL 18, database `foodwatch`. **All data is synthetic** (teaching dataset): it must never be presented as real prices.

## Tables and relationships

```mermaid
erDiagram
    countries ||--o{ markets : "has (2 per country)"
    countries ||--o{ price_observations : "observed in"
    markets ||--o{ price_observations : "recorded at"
    commodities ||--o{ price_observations : "priced"
    global_price_indices {
        bigint index_observation_id PK
    }
```

| Table | Rows | Primary key | Foreign keys | Meaning |
|---|---|---|---|---|
| `countries` | 5 | `country_id` | none | Algeria, Morocco, Tunisia, Egypt, France, with currency and region |
| `commodities` | 20 | `commodity_id` | none | Food items, category (9 categories) and unit (kg, liter, dozen) |
| `markets` | 10 | `market_id` | `country_id` -> `countries` | 2 markets per country, Retail or Wholesale |
| `price_observations` | 10,000 | `observation_id` | `country_id` -> `countries`, `commodity_id` -> `commodities`, `market_id` -> `markets`, `(market_id, country_id)` -> `markets` | **Fact table.** One price per commodity x market x month |
| `global_price_indices` | 250 | `index_observation_id` | none | Synthetic international index, 5 food groups x 50 months. Standalone series |

Relationship cardinalities (all one-to-many, one side first): country -> markets, country -> observations, commodity -> observations, market -> observations. `global_price_indices` is **not linked** to the other tables; relate it only by date.

## Constraints that protect the data
- Primary keys on every table; `NOT NULL` on all key attributes.
- `CHECK (price_local > 0)`, `CHECK (price_usd_per_unit > 0)`, `CHECK (index_value > 0)`.
- `UNIQUE (market_id, commodity_id, observation_date)`: no duplicate observation.
- Composite foreign key `(market_id, country_id)`: an observation's country always equals its market's country (`03_constraints.sql`).
- Indexes: `idx_prices_date`, `idx_prices_country_commodity`, `idx_prices_market` (created by `01_schema.sql`).

## Views
| View | Grain | Rows | Use |
|---|---|---|---|
| `vw_monthly_trends` | country x commodity x month | 5,000 | Monthly average prices (local and USD) |
| `vw_country_comparison` | commodity x country | 100 | Average local price over the whole period |
| `vw_bi_price_observations` | observation | 10,000 | Flat table with all names (country, market, commodity, category), year and month |
| `vw_bi_monthly_prices` | country x commodity x month | 5,000 | Flat monthly table with `monthly_change_pct` |

## Time, units and currencies (what to watch)
- Period: 2022-01-01 to 2026-02-01, 50 monthly periods. Dates are the first day of the month.
- `price_local` is in the country's currency (DZD, MAD, TND, EGP, EUR): **never add or average local prices across countries.**
- `price_usd_per_unit` uses fixed, illustrative exchange rates: use it for country comparisons, with that caveat.
- Units differ: milk per liter, eggs per dozen, the rest per kg. Compare prices only within the same commodity.
- Do not join `price_observations` to another one-to-many table without controlling the aggregation, or totals get duplicated.

## KPI definitions used so far
These must stay identical to `analytics/kpi_definitions.md` (owner: Celia).
- **Monthly price**: average `price_local` per country, commodity and month (`vw_monthly_trends`).
- **% change** (per country and commodity) = (last monthly price - first monthly price) / first monthly price x 100.
- **Volatility** = sample standard deviation of `monthly_change_pct` (month-over-month % change).
- When several countries are combined, compute per country first, then average, so currencies are never mixed.

## Reference figures (to validate any import)
| Check | Expected |
|---|---|
| Rows | 10,000 / 5 / 20 / 10 / 250 |
| Observations per country | 2,000 each |
| Average `price_local` | Algeria 287.26, Egypt 89.86, France 2.98, Morocco 23.35, Tunisia 7.09 |
| Average `price_usd_per_unit` | Algeria 2.13, Egypt 1.87, France 3.24, Morocco 2.33, Tunisia 2.29 |
| Observations per category | Bakery 500, Cereals 2,000, Dairy 1,000, Fruits 500, Meat 1,000, Oils 1,000, Other essentials 500, Pulses 1,500, Vegetables 2,000 |
| Sum of `price_usd_per_unit` | 23,721.40 |
| Period | 2022-01-01 to 2026-02-01 |

`database/07_verification.sql` checks all of these and reports OK or MISMATCH.
