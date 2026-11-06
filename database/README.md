# Database (owner: Aya)

PostgreSQL 18, database name: `foodwatch`. All data is SYNTHETIC.

## Folder layout
- `schema/schema.sql`: the 5 tables (countries, commodities, markets, price_observations, global_price_indices)
- `constraints/constraints.sql`: extra constraints added after the audit
- `views/`: analytical views (Day 2)
- `indexes/`: indexes justified by EXPLAIN ANALYZE (Day 4)
- `seed/`: database dump (`foodwatch_dump.sql`)

## Restore option 1: from the dump
1. In pgAdmin, create a database named `foodwatch`
2. Open `seed/foodwatch_dump.sql` in the Query Tool on that database and run it

## Restore option 2: from the raw CSV files
1. Create the database `foodwatch` and run `schema/schema.sql`
2. Import the CSVs from `data/raw/` in this order: countries, commodities, markets, price_observations, global_price_indices (pgAdmin: right-click the table, Import/Export Data, header ON, delimiter `,`)
3. Run `constraints/constraints.sql`

## Day 1 audit
- Row counts: price_observations 10000, countries 5, commodities 20, markets 10, global_price_indices 250
- Date coverage: 2022-01-01 to 2026-02-01
- Duplicates: none (also prevented by UNIQUE (market_id, commodity_id, observation_date))
- Nulls and invalid prices: none (NOT NULL and CHECK price > 0 constraints in place)
- Unit and currency consistency: OK
- Market/country consistency: OK, then enforced with a composite foreign key (`constraints/constraints.sql`)
- Note: the dataset is very clean (no missing values, no duplicates). A cleaning step for real data is not exercised.
