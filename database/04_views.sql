-- FoodWatch views (synthetic data). Safe to re-run: CREATE OR REPLACE.
-- Run after 01_schema.sql, 02_insert_data.sql and 03_constraints.sql.

-- 1. Monthly average prices per country and commodity (month grain).
--    The local average is NOT rounded, so monthly % changes stay accurate.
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

-- 3. BI-ready flat table: one row per observation, with all descriptive names.
--    Grain: commodity x market x month (10,000 rows). Handy for BI tools that prefer one table.
CREATE OR REPLACE VIEW vw_bi_price_observations AS
SELECT
    p.observation_id,
    p.observation_date,
    EXTRACT(YEAR FROM p.observation_date)::int  AS year,
    EXTRACT(MONTH FROM p.observation_date)::int AS month,
    co.country_id,
    co.country_name,
    co.region,
    p.currency_code,
    m.market_id,
    m.market_name,
    m.market_type,
    c.commodity_id,
    c.commodity_name,
    c.category,
    p.unit,
    p.price_local,
    p.price_usd_per_unit,
    p.price_type,
    p.data_origin
FROM price_observations p
JOIN countries co   ON co.country_id = p.country_id
JOIN markets m      ON m.market_id = p.market_id
JOIN commodities c  ON c.commodity_id = p.commodity_id;

-- 4. BI-ready monthly table: one row per country x commodity x month (5,000 rows),
--    with the month-over-month % change (NULL for the first month of each series).
--    Volatility = standard deviation of monthly_change_pct (see docs/database_structure.md).
CREATE OR REPLACE VIEW vw_bi_monthly_prices AS
SELECT
    t.country_id,
    co.country_name,
    co.currency_code,
    t.commodity_id,
    c.commodity_name,
    c.category,
    c.unit,
    t.month_date,
    t.avg_price_local,
    t.avg_price_usd_per_unit,
    (t.avg_price_local / NULLIF(LAG(t.avg_price_local) OVER (
        PARTITION BY t.country_id, t.commodity_id ORDER BY t.month_date), 0) - 1) * 100
        AS monthly_change_pct
FROM vw_monthly_trends t
JOIN countries co   ON co.country_id = t.country_id
JOIN commodities c  ON c.commodity_id = t.commodity_id;
