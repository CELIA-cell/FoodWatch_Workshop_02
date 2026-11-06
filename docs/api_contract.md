# FoodWatch API contract (v1)

Base URL: http://localhost:5000/api
Format: JSON, field names in snake_case, dates as YYYY-MM-DD.
All data is SYNTHETIC.

## Common query parameters
- country_id (int, optional)
- commodity_id (int, optional)
- category (string, optional, e.g. "Cereals")
- from, to (date, optional; default = full range 2022-01-01 to 2026-02-01)

## Errors
- 400: {"error": "Invalid date format"}
- 500: {"error": "Database error"}
- Empty result: 200 with [] (lists) or null values (KPIs), never an error.

## GET /filters
Returns: {
  "countries": [{"country_id":1,"country_name":"Algeria","currency_code":"DZD"}],
  "commodities": [{"commodity_id":1,"commodity_name":"Wheat flour","category":"Cereals","unit":"kg"}],
  "categories": ["Cereals","Vegetables"],
  "date_min": "2022-01-01", "date_max": "2026-02-01"
}

## GET /kpis  (country_id, category, from, to)
Returns: {
  "avg_price": 123.45, "currency_code": "DZD",
  "pct_change": 12.3, "start_date": "2022-01-01", "end_date": "2026-02-01",
  "top_riser": {"commodity_name":"Eggs","pct_change":35.2},
  "most_volatile": {"commodity_name":"Tomatoes","volatility":6.1}
}

## GET /trends  (country_id, commodity_id, from, to)
Returns: [{"observation_date":"2022-01-01","avg_price_local":119.31,
           "currency_code":"DZD","unit":"kg"}]

## GET /country-comparison  (commodity_id, from, to)
Returns: [{"country_name":"Algeria","avg_price_usd_per_unit":0.88,"unit":"kg"}]
Note: USD values use illustrative fixed exchange rates.

## GET /commodity-ranking  (country_id, from, to, metric=increase|volatility, limit=5)
Returns: [{"commodity_name":"Eggs","category":"Dairy","value":35.2,"metric":"increase"}]

## GET /global-indices  (from, to)
Returns: [{"observation_date":"2022-01-01","food_group":"Cereals","index_value":102.32}]

## Definitions (agreed with Analytics)
- pct_change = (latest - earliest) / earliest * 100, dates returned in the response
- volatility = standard deviation of monthly % returns over the selected period