# Database (owner: Aya)

PostgreSQL 18, database name: `foodwatch`. All data is SYNTHETIC.

## Folder layout
- `schema/schema.sql`: the 5 tables (countries, commodities, markets, price_observations, global_price_indices)
- `constraints/constraints.sql`: extra constraints added after the audit
- `views/views.sql`: analytical views used by the API
- `indexes/`: indexes justified by EXPLAIN ANALYZE (Day 4)
- `seed/foodwatch_dump.sql`: database dump (plain SQL, tables, data, constraints and views)

## Restore, option 1: from the dump
1. In pgAdmin, create a database named `foodwatch`
2. Open the Query Tool on it, open `seed/foodwatch_dump.sql` and run it
3. If you get "relation already exists", the database was not empty: drop it and start again

## Restore, option 2: from the raw CSV files (always works)
1. Create the database `foodwatch` and run `schema/schema.sql`
2. Import the CSVs from `data/raw/` in this order: countries, commodities, markets, price_observations, global_price_indices (pgAdmin: right-click the table, Import/Export Data, header ON, delimiter `,`)
3. Run `constraints/constraints.sql`
4. Run `views/views.sql`

## Check the result
```sql
SELECT 'price_observations' AS t, count(*) FROM price_observations
UNION ALL SELECT 'countries', count(*) FROM countries
UNION ALL SELECT 'commodities', count(*) FROM commodities
UNION ALL SELECT 'markets', count(*) FROM markets
UNION ALL SELECT 'global_price_indices', count(*) FROM global_price_indices;
```
Expected: 10000, 5, 20, 10, 250. Then `SELECT count(*) FROM vw_monthly_trends;` should return 5000.

## Day 1 audit
- Row counts as above; date coverage 2022-01-01 to 2026-02-01
- Duplicates: none (also prevented by UNIQUE (market_id, commodity_id, observation_date))
- Nulls and invalid prices: none (NOT NULL and CHECK price > 0 constraints in place)
- Unit and currency consistency: OK
- Market/country consistency: OK, enforced with a composite foreign key (`constraints/constraints.sql`)
- Note: the dataset is very clean (no missing values, no duplicates). A cleaning step for real data is not exercised.
