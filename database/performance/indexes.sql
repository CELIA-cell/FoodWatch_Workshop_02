-- Candidate index for the API filters (country, commodity, date range).
-- Keep it ONLY if explain_analyze.sql shows a real improvement (see README.md).
-- The UNIQUE (market_id, commodity_id, observation_date) constraint already creates an index,
-- but it starts with market_id, which the API never filters on.
CREATE INDEX IF NOT EXISTS idx_obs_country_commodity_date
    ON price_observations (country_id, commodity_id, observation_date);

ANALYZE price_observations;

-- To undo:
-- DROP INDEX IF EXISTS idx_obs_country_commodity_date;
