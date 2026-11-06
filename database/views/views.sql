-- FoodWatch analytical views (synthetic data).
-- Safe to re-run: CREATE OR REPLACE.

-- 1. Monthly average prices per country and commodity.
--    The local average is NOT rounded here so that monthly % returns stay accurate
--    (low-price currencies such as EUR would be distorted by rounding to 2 decimals).
--    Used by: /trends, /country-comparison, /kpis, /commodity-ranking
CREATE OR REPLACE VIEW vw_monthly_trends AS
SELECT
    country_id,
    commodity_id,
    to_char(observation_date, 'YYYY-MM-01')::date AS month_date,
    AVG(price_local)::numeric AS avg_price_local,
    AVG(price_usd_per_unit)::numeric AS avg_price_usd_per_unit
FROM price_observations
GROUP BY country_id, commodity_id, to_char(observation_date, 'YYYY-MM-01');

-- 2. Average price per commodity and country over the whole period (local currency).
--    Kept for ad-hoc analysis; the API compares countries in USD via vw_monthly_trends.
CREATE OR REPLACE VIEW vw_country_comparison AS
SELECT
    p.commodity_id,
    c.country_id,
    c.country_name,
    c.currency_code,
    ROUND(AVG(p.price_local)::numeric, 2) AS avg_price_local
FROM price_observations p
JOIN countries c ON p.country_id = c.country_id
GROUP BY p.commodity_id, c.country_id, c.country_name, c.currency_code;
