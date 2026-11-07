-- OPTIONAL. 01_schema.sql already creates three indexes:
--   idx_prices_date (observation_date), idx_prices_country_commodity (country_id, commodity_id),
--   idx_prices_market (market_id).
-- This extra composite index also covers the date range. Keep it ONLY if EXPLAIN ANALYZE
-- shows a clear improvement (see the performance notes), otherwise drop it.
CREATE INDEX IF NOT EXISTS idx_obs_country_commodity_date
    ON price_observations (country_id, commodity_id, observation_date);
ANALYZE price_observations;

-- To undo:
-- DROP INDEX IF EXISTS idx_obs_country_commodity_date;
