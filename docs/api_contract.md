# FoodWatch API contract (v2)

Base URL: `http://localhost:5000/api`
Format: JSON, `snake_case` field names, dates as `YYYY-MM-DD`, prices as JSON numbers.
**All data is SYNTHETIC.** Do not present it as real market prices.

## Common query parameters
All optional unless stated. Each endpoint lists the ones it uses.

| Parameter | Type | Meaning |
|---|---|---|
| `country_id` | integer | Country filter |
| `commodity_id` | integer | Commodity filter |
| `category` | string (1 to 50 chars) | Commodity category, e.g. `Cereals` |
| `from`, `to` | `YYYY-MM-DD` | Period (inclusive; `from` is rounded down to the month start). Default: full range 2022-01-01 to 2026-02-01 |
| `metric` | `increase` or `volatility` | Ranking metric (`/commodity-ranking`) |
| `limit` | integer 1 to 20 | Ranking size, default 5 |

## Errors
| Status | Body | When |
|---|---|---|
| 400 | `{"error": "<message>"}` | Invalid or missing parameter (non-numeric id, impossible date, `from` after `to`, repeated parameter, unknown `metric`) |
| 404 | `{"error": "Not found"}` | Unknown route |
| 500 | `{"error": "Database error"}` | Database problem |

An empty result is **never** an error: lists return `[]` and `/kpis` returns `null` values with `observation_count: 0`.

## GET /health
`{"status": "ok"}`

## GET /filters
Values for the dashboard filters.
```json
{
  "countries": [{"country_id": 1, "country_name": "Algeria", "currency_code": "DZD"}],
  "commodities": [{"commodity_id": 1, "commodity_name": "Wheat flour", "category": "Cereals", "unit": "kg"}],
  "categories": ["Bakery", "Cereals"],
  "date_min": "2022-01-01",
  "date_max": "2026-02-01"
}
```

## GET /kpis
Parameters: `country_id`, `commodity_id`, `category`, `from`, `to`
```json
{
  "avg_price": 287.26,
  "currency_code": "DZD",
  "unit": null,
  "pct_change": 13.85,
  "start_date": "2022-01-01",
  "end_date": "2026-02-01",
  "top_riser": {"commodity_name": "Dry beans", "pct_change": 24.19},
  "most_volatile": {"commodity_name": "Potatoes", "volatility": 4.79},
  "observation_count": 2000
}
```
- `avg_price`: average observed price. In local currency when the filters select one country; otherwise in **USD per unit**, and then `currency_code` is `"USD"`.
- `unit`: set only when all selected commodities share the same unit, otherwise `null`. An average over commodities with different units (kg, liter, dozen) is an indicator, not a price: pick a `commodity_id` for a meaningful price.
- `pct_change`: mean of the per-commodity % changes over the period (see Definitions).
- `start_date`, `end_date`: first and last month actually used.

## GET /trends
Parameters: `country_id`, `commodity_id`, `category`, `from`, `to`
One row per country, commodity and month, ordered by country, commodity, date. `observation_date` is the first day of the month.
```json
[
  {
    "observation_date": "2022-01-01",
    "country_id": 1, "country_name": "Algeria",
    "commodity_id": 1, "commodity_name": "Wheat flour",
    "avg_price_local": 120.59, "currency_code": "DZD", "unit": "kg",
    "avg_price_usd_per_unit": 0.8933
  }
]
```
Filter by country and commodity for a single line chart. Without filters the endpoint returns about 5,000 rows.

## GET /country-comparison
Parameters: `commodity_id` (**required**), `from`, `to`
Average USD price per unit in each country, highest first. USD values use illustrative fixed exchange rates, so countries are comparable.
```json
[
  {"country_id": 5, "country_name": "France", "currency_code": "EUR", "unit": "kg", "avg_price_usd_per_unit": 1.4229}
]
```

## GET /commodity-ranking
Parameters: `country_id`, `category`, `from`, `to`, `metric` (default `increase`), `limit` (default 5)
```json
[
  {"commodity_id": 12, "commodity_name": "Dry beans", "category": "Pulses", "value": 24.19, "metric": "increase"}
]
```
`value` is a % change for `increase`, and a volatility (in percentage points) for `volatility`.

## GET /global-indices
Parameters: `from`, `to`
Synthetic international index series, ordered by date then food group.
```json
[{"observation_date": "2022-01-01", "food_group": "Cereals", "index_value": 102.32}]
```

## Definitions
These must match `analytics/kpi_definitions.md`.
- **Monthly price**: average of `price_local` for a country, commodity and month.
- **pct_change** (per country and commodity) = (last monthly price - first monthly price) / first monthly price x 100, over the selected period. When several countries are selected, the per-country values are averaged, so currencies are never mixed.
- **volatility** = sample standard deviation of the monthly % returns (month over month, local currency), averaged over countries when several are selected.
- **Ranking and top_riser / most_volatile** use these two measures per commodity.
