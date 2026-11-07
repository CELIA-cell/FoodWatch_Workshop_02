-- ALTERNATIVE to 02_insert_data.sql, for psql users only (\copy is a psql command, not SQL:
-- it does NOT work in the pgAdmin Query Tool).
-- Run from the project root so the relative paths resolve:
--   psql -U postgres -d foodwatch -f database/02b_load_data_copy.sql
-- Run AFTER 01_schema.sql, in an empty database. The order matters (foreign keys).
\copy countries FROM 'data/raw/countries.csv' CSV HEADER
\copy commodities FROM 'data/raw/commodities.csv' CSV HEADER
\copy markets FROM 'data/raw/markets.csv' CSV HEADER
\copy price_observations FROM 'data/raw/price_observations.csv' CSV HEADER
\copy global_price_indices FROM 'data/raw/global_price_indices.csv' CSV HEADER
