# FoodWatch architecture

> All data in this project is **synthetic**. Results describe the generated dataset, not real food prices or real household affordability.

## 1. Problem and decisions supported
**Problem.** Which essential food commodities show significant price increases or volatility, and where should monitoring or affordability measures be prioritised?

**Decisions supported.** The decision-maker uses the dashboard to:
- spot commodities with the largest price increase over a period (ranking, top riser);
- spot unstable commodities (volatility);
- compare the same commodity across countries on a common basis (USD per unit);
- put national trends in the context of international price indices.

## 2. Overview

```mermaid
flowchart LR
    A["Raw CSV files<br/>data/raw (synthetic)"] -->|"schema.sql + import<br/>constraints.sql"| B[("PostgreSQL 18<br/>tables")]
    B -->|"views.sql"| C["SQL views<br/>vw_monthly_trends"]
    C --> D["Express API<br/>aggregation queries<br/>+ validation"]
    B --> D
    D -->|"JSON over HTTP<br/>docs/api_contract.md"| E["React dashboard<br/>filters, KPIs, charts"]
    B -.->|"analytical SQL"| F["Analytics<br/>queries, findings"]
    B -.->|"validation SQL"| G["Data quality<br/>checks, dictionary"]
    E --> H["Decision-maker"]
```

## 3. Components and roles

| Component | Technology | Role | Owner |
|---|---|---|---|
| Source data | CSV files in `data/raw/` | 5 synthetic files, kept unchanged | shared |
| Database | PostgreSQL 18 | Stores the data, enforces integrity (keys, constraints), runs the analysis in SQL | Aya |
| Views | SQL (`database/views/views.sql`) | Monthly aggregation reused by all endpoints | Aya |
| API | Node.js + Express | Validates requests, runs parameterised SQL, returns JSON | Aya |
| Dashboard | React + Vite | Filters, KPI cards, charts, rankings, synthetic-data notice | Sara |
| Analytics | SQL, Python | Business questions, KPI definitions, findings | Celia |
| Data quality | SQL, Markdown | Validation checks, data dictionary, limitations | Hiba |

## 4. Data model

```mermaid
erDiagram
    countries ||--o{ markets : has
    countries ||--o{ price_observations : "observed in"
    markets ||--o{ price_observations : "recorded at"
    commodities ||--o{ price_observations : "priced"
    countries { int country_id PK
                string country_name
                char currency_code
                string region }
    commodities { int commodity_id PK
                  string commodity_name
                  string category
                  string unit }
    markets { int market_id PK
              string market_name
              int country_id FK
              string market_type }
    price_observations { bigint observation_id PK
                         int country_id FK
                         int commodity_id FK
                         int market_id FK
                         date observation_date
                         numeric price_local
                         char currency_code
                         numeric price_usd_per_unit
                         string price_type }
    global_price_indices { bigint index_observation_id PK
                           date observation_date
                           string food_group
                           numeric index_value }
```

- `price_observations` is the main fact table (10,000 rows, 2022-01 to 2026-02). `countries`, `commodities` and `markets` are its dimensions, so the analysis uses 4 related tables.
- `global_price_indices` (250 rows) is a supporting, standalone series of international indices.
- A composite foreign key `(market_id, country_id)` guarantees that an observation's country is the country of its market (`database/constraints/constraints.sql`).
- A `UNIQUE (market_id, commodity_id, observation_date)` constraint prevents duplicate observations.

## 5. How SQL turns raw data into information

| Step | SQL technique | Result |
|---|---|---|
| Integrity | Primary and foreign keys, `CHECK (price > 0)`, `UNIQUE` | Clean, consistent rows |
| Preparation | `GROUP BY` country, commodity and month in `vw_monthly_trends` | One comparable monthly price per series |
| Integration | `JOIN` with `countries` and `commodities` | Names, currencies, units and categories next to the numbers |
| Analysis | Window function `LAG()` for month-over-month returns, `STDDEV_SAMP()`, `ARRAY_AGG(... ORDER BY ...)` for first and last price | % change and volatility per commodity |
| Aggregation | Averages over countries and categories | KPIs and rankings |

**Worked example** (Algeria, wheat flour, synthetic data):
1. Raw rows: 2 market observations per month, for example January 2022 prices averaging 120.59 DZD/kg.
2. Monthly series: 50 monthly prices, from 120.59 DZD (2022-01) to 137.00 DZD (2026-02).
3. KPI: price change of about **+13.6 %** over the period; monthly returns have a standard deviation of about **3.8 points** (volatility).
4. Dashboard: the same figures appear as a KPI card, a trend line and a ranking position, with the decision "monitor this commodity".

## 6. Why these choices

| Choice | Justification |
|---|---|
| **PostgreSQL** | Required by the workshop. Relational integrity (keys, constraints) protects data quality, and it provides the analytical SQL we need: window functions, aggregates, views |
| **SQL for the analysis** | The calculations (monthly aggregation, returns, volatility) live next to the data, are reproducible, and are the same ones Analytics runs, which keeps all figures consistent |
| **Views** | Define the monthly aggregation once and reuse it in every endpoint |
| **Separate API layer** | A browser must not hold database credentials. The API validates input, uses parameterised queries (no SQL injection) and gives the dashboard a stable JSON contract |
| **Contract first** | `docs/api_contract.md` lets the dashboard and the backend be built in parallel with sample data |
| **USD per unit for country comparison** | Local currencies cannot be compared (1 DZD is not 1 EUR). The dataset provides a USD price per unit with illustrative fixed exchange rates |
| **Per-country computation, then averaging** | Percentage changes and volatility are computed in each country's own currency, so currencies are never mixed |
| **Local setup** | The scope is a prototype, not a production system: everything runs on each member's computer |

## 7. Request flow (example)
1. The user selects Algeria and Wheat flour in the dashboard.
2. The dashboard calls `GET /api/trends?country_id=1&commodity_id=1` and `GET /api/kpis?country_id=1&commodity_id=1`.
3. The API validates the parameters (400 on invalid input) and runs a parameterised SQL query against the view.
4. PostgreSQL returns the monthly series; the API sends JSON with numbers, dates (`YYYY-MM-DD`), currency and unit.
5. The dashboard draws the chart and cards, with the "synthetic data" notice.

## 8. Known limits (see also the data-quality report)
- Synthetic, very clean data: no missing values or duplicates, so real-world cleaning is not exercised.
- Exchange rates are fixed and illustrative.
- Averages over commodities with different units (kg, liter, dozen) are indicators, not prices.
- Local deployment only: no authentication, no caching, no automated data refresh.
