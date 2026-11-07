-- OPTIONAL scalability experiment (about 1,000,000 rows). Does not touch the real tables.
-- Shows what happens when the data grows 100 times: this is the evidence for the
-- "SQL query optimisation" open issue. Drop the test table when you are done.

-- 1. Build a 100x copy (no constraints, no indexes)
DROP TABLE IF EXISTS obs_scale_test;
CREATE TABLE obs_scale_test AS
SELECT o.observation_id + g * 1000000 AS observation_id,
       o.country_id, o.commodity_id, o.market_id, o.observation_date,
       o.price_local, o.currency_code, o.unit, o.price_usd_per_unit
FROM price_observations o
CROSS JOIN generate_series(1, 100) AS g;
ANALYZE obs_scale_test;
SELECT count(*) FROM obs_scale_test;   -- expect 1000000

-- 2. WITHOUT index: note Execution Time and the scan type (probably Seq Scan)
EXPLAIN (ANALYZE, BUFFERS)
SELECT AVG(price_local), AVG(price_usd_per_unit), COUNT(*)
FROM obs_scale_test
WHERE country_id = 1 AND commodity_id = 1
  AND observation_date >= '2023-01-01' AND observation_date <= '2025-12-31';

-- 3. WITH index
CREATE INDEX idx_scale_country_commodity_date
    ON obs_scale_test (country_id, commodity_id, observation_date);
ANALYZE obs_scale_test;

EXPLAIN (ANALYZE, BUFFERS)
SELECT AVG(price_local), AVG(price_usd_per_unit), COUNT(*)
FROM obs_scale_test
WHERE country_id = 1 AND commodity_id = 1
  AND observation_date >= '2023-01-01' AND observation_date <= '2025-12-31';

-- 4. Clean up
-- DROP TABLE obs_scale_test;
