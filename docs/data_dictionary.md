# Data dictionary (all data is SYNTHETIC)

| Table | Column | Type | Meaning |
|---|---|---|---|
| countries | country_id (PK) | int | Country identifier |
| | country_name | text | Algeria, Morocco, Tunisia, Egypt, France |
| | currency_code | char(3) | DZD, MAD, TND, EGP, EUR |
| | region | text | Region of the country |
| commodities | commodity_id (PK) | int | Commodity identifier |
| | commodity_name | text | 20 essential food items |
| | category | text | 9 categories (Cereals, Dairy, Meat, Oils, Pulses, Vegetables, Fruits, Bakery, Other essentials) |
| | unit | text | kg, liter or dozen |
| markets | market_id (PK) | int | Market identifier |
| | market_name | text | 2 markets per country |
| | country_id (FK) | int | Country of the market |
| | market_type | text | Retail or Wholesale |
| price_observations | observation_id (PK) | bigint | Observation identifier |
| | country_id, commodity_id, market_id (FK) | int | Links to the three dimension tables |
| | observation_date | date | First day of the month (2022-01-01 to 2026-02-01) |
| | price_local | numeric | Price in the country's currency, per unit |
| | currency_code | char(3) | Currency of `price_local` |
| | unit | text | Unit of the price |
| | price_usd_per_unit | numeric | Price in USD (fixed illustrative exchange rates) |
| | price_type | text | Retail (8,000 rows) or Wholesale (2,000 rows) |
| | data_origin | text | Always SYNTHETIC |
| global_price_indices | index_observation_id (PK) | bigint | Identifier |
| | observation_date, food_group | date, text | Month; Cereals, Dairy, Meat, Sugar, Vegetable oils |
| | index_value | numeric | Synthetic international index |
| | unit, data_origin | text | index_points; SYNTHETIC |

Views: see `docs/database_structure.md`.
