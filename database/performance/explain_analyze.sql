-- Run each query in the pgAdmin Query Tool on the `foodwatch` database.
-- 1) Run the whole file BEFORE creating indexes, and note "Execution Time" and the plan type.
-- 2) Run indexes.sql, then ANALYZE, then run this file again.
-- Tip: run each query twice and keep the second timing (warm cache).

-- Q1: /kpis, price part (country, period)
EXPLAIN (ANALYZE, BUFFERS)
SELECT AVG(p.price_local), AVG(p.price_usd_per_unit), COUNT(*),
       COUNT(DISTINCT p.currency_code), COUNT(DISTINCT p.unit)
FROM price_observations p
JOIN commodities c ON c.commodity_id = p.commodity_id
WHERE p.country_id = 1
  AND p.observation_date >= '2023-01-01'::date
  AND p.observation_date <= '2025-12-31'::date;

-- Q2: /kpis and /commodity-ranking, statistics part (heaviest query: view + window function)
EXPLAIN (ANALYZE, BUFFERS)
WITH monthly AS (
  SELECT t.country_id, t.commodity_id, t.month_date, t.avg_price_local,
         (t.avg_price_local / NULLIF(LAG(t.avg_price_local) OVER (
            PARTITION BY t.country_id, t.commodity_id ORDER BY t.month_date), 0) - 1) * 100
           AS monthly_return
  FROM vw_monthly_trends t
  JOIN commodities c ON c.commodity_id = t.commodity_id
  WHERE t.country_id = 1
    AND t.month_date >= date_trunc('month', '2023-01-01'::date)::date
    AND t.month_date <= '2025-12-31'::date
),
per_country AS (
  SELECT country_id, commodity_id,
         (ARRAY_AGG(avg_price_local ORDER BY month_date))[1]      AS first_price,
         (ARRAY_AGG(avg_price_local ORDER BY month_date DESC))[1] AS last_price,
         STDDEV_SAMP(monthly_return) AS volatility,
         MIN(month_date) AS start_date,
         MAX(month_date) AS end_date
  FROM monthly
  GROUP BY country_id, commodity_id
)
SELECT c.commodity_id, c.commodity_name, c.category,
       AVG((pc.last_price - pc.first_price) / NULLIF(pc.first_price, 0) * 100) AS pct_change,
       AVG(pc.volatility) AS volatility
FROM per_country pc
JOIN commodities c ON c.commodity_id = pc.commodity_id
GROUP BY c.commodity_id, c.commodity_name, c.category
ORDER BY c.commodity_name;

-- Q3: /country-comparison (one commodity, all countries)
EXPLAIN (ANALYZE, BUFFERS)
SELECT co.country_id, co.country_name, co.currency_code, c.unit,
       ROUND(AVG(t.avg_price_usd_per_unit), 4) AS avg_price_usd_per_unit
FROM vw_monthly_trends t
JOIN countries co  ON co.country_id = t.country_id
JOIN commodities c ON c.commodity_id = t.commodity_id
WHERE t.commodity_id = 1
GROUP BY co.country_id, co.country_name, co.currency_code, c.unit
ORDER BY avg_price_usd_per_unit DESC;

-- Q4: /trends (one country, one commodity)
EXPLAIN (ANALYZE, BUFFERS)
SELECT t.month_date, ROUND(t.avg_price_local, 2), ROUND(t.avg_price_usd_per_unit, 4)
FROM vw_monthly_trends t
WHERE t.country_id = 1 AND t.commodity_id = 1
ORDER BY t.month_date;
