-- Optional: export BI-compatible CSV files (UTF-8, comma separator, header row).
-- The 5 original CSV files in data/raw/ can already be imported directly.
-- These exports add the two flat, ready-to-use tables.
--
-- With psql, from the project root (create the folder first: mkdir data\bi_export):
\copy (SELECT * FROM vw_bi_price_observations ORDER BY observation_id) TO 'data/bi_export/bi_price_observations.csv' CSV HEADER
\copy (SELECT * FROM vw_bi_monthly_prices ORDER BY country_id, commodity_id, month_date) TO 'data/bi_export/bi_monthly_prices.csv' CSV HEADER
\copy (SELECT * FROM global_price_indices ORDER BY observation_date, food_group) TO 'data/bi_export/global_price_indices.csv' CSV HEADER
--
-- With pgAdmin (no psql): run `SELECT * FROM vw_bi_price_observations;` in the Query Tool,
-- then click the "Download as CSV" icon (arrow pointing down) in the results toolbar.
-- Repeat for vw_bi_monthly_prices and global_price_indices.
