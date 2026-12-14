-- FoodWatch: analytical SQL queries (SYNTHETIC data). Run after 01 to 04, in the pgAdmin Query Tool.
-- Each query answers one business question (see docs/business_questions.md).
-- "Expected" values were checked against the CSV files with an independent calculation.

-- Q1. Coverage. Expected: 10000, 5, 10, 20, 2022-01-01, 2026-02-01
SELECT count(*) AS observations, count(DISTINCT country_id) AS countries, count(DISTINCT market_id) AS markets,
       count(DISTINCT commodity_id) AS commodities, min(observation_date) AS first_date, max(observation_date) AS last_date
FROM price_observations;

-- Q2. Monthly price trend and month-over-month change (Algeria, wheat flour). Expected: 50 rows, first month 120.59 DZD
SELECT month_date, ROUND(avg_price_local, 2) AS avg_price_dzd, ROUND(monthly_change_pct, 2) AS mom_pct
FROM vw_bi_monthly_prices
WHERE country_name = 'Algeria' AND commodity_name = 'Wheat flour'
ORDER BY month_date;

-- Q3. Which commodities rose the most, and which are the most volatile?
--     Cumulative change = (last monthly price - first) / first; volatility = std. deviation of monthly % changes.
--     Computed per country in local currency, then averaged (currencies are never mixed).
--     Expected top 3 rise: Beef 21.6, Eggs 21.2, Milk 20.3. Most volatile: Potatoes 4.8, Onions 4.4, Carrots 4.4
WITH per_country AS (
    SELECT country_name, commodity_name, category,
           (ARRAY_AGG(avg_price_local ORDER BY month_date))[1]      AS first_price,
           (ARRAY_AGG(avg_price_local ORDER BY month_date DESC))[1] AS last_price,
           STDDEV_SAMP(monthly_change_pct)                          AS volatility
    FROM vw_bi_monthly_prices
    GROUP BY country_name, commodity_name, category
)
SELECT commodity_name, category,
       ROUND(AVG((last_price - first_price) / first_price * 100), 1) AS cumulative_change_pct,
       ROUND(AVG(volatility), 2)                                     AS volatility_pts
FROM per_country
GROUP BY commodity_name, category
ORDER BY cumulative_change_pct DESC;

-- Q4. The same measures by food category. Expected rise: Dairy 20.7, Meat 19.4, Fruits 17.5, Oils 17.0 ... Bakery 13.6
WITH per_country AS (
    SELECT country_name, commodity_name, category,
           (ARRAY_AGG(avg_price_local ORDER BY month_date))[1]      AS first_price,
           (ARRAY_AGG(avg_price_local ORDER BY month_date DESC))[1] AS last_price,
           STDDEV_SAMP(monthly_change_pct)                          AS volatility
    FROM vw_bi_monthly_prices
    GROUP BY country_name, commodity_name, category
)
SELECT category,
       ROUND(AVG((last_price - first_price) / first_price * 100), 1) AS cumulative_change_pct,
       ROUND(AVG(volatility), 2)                                     AS volatility_pts
FROM per_country
GROUP BY category
ORDER BY cumulative_change_pct DESC;

-- Q5. Annual price change (year over year). Expected: 2023 0.4, 2024 4.1, 2025 2.9, 2026 4.6 (2026 = 2 months only)
WITH yearly AS (
    SELECT country_name, commodity_name, EXTRACT(YEAR FROM month_date)::int AS year, AVG(avg_price_local) AS avg_price
    FROM vw_bi_monthly_prices
    GROUP BY country_name, commodity_name, EXTRACT(YEAR FROM month_date)::int
), yoy AS (
    SELECT year, (avg_price / LAG(avg_price) OVER (PARTITION BY country_name, commodity_name ORDER BY year) - 1) * 100 AS yoy_pct
    FROM yearly
)
SELECT year, ROUND(AVG(yoy_pct), 1) AS avg_yoy_pct
FROM yoy
WHERE yoy_pct IS NOT NULL
GROUP BY year
ORDER BY year;

-- Q6. Country comparison on a common basis: average USD price per kg of wheat flour (fixed illustrative rates).
--     Expected: France 1.42, Morocco 1.03, Tunisia 1.01, Algeria 0.93, Egypt 0.83
SELECT country_name, ROUND(AVG(avg_price_usd_per_unit), 2) AS avg_usd_per_kg
FROM vw_bi_monthly_prices
WHERE commodity_name = 'Wheat flour'
GROUP BY country_name
ORDER BY avg_usd_per_kg DESC;

-- Q7. Price alerts: pairs whose latest monthly rise exceeds 5 %. Expected: 18 rows (none above 10 %)
SELECT country_name, commodity_name, ROUND(monthly_change_pct, 1) AS mom_pct
FROM vw_bi_monthly_prices
WHERE month_date = (SELECT MAX(month_date) FROM vw_bi_monthly_prices)
  AND monthly_change_pct > 5
ORDER BY monthly_change_pct DESC;

-- Q8. Food-pressure proxy: cost of a reference basket (1 unit of each item, local currency), base 100 = first month.
--     Expected last month: Algeria 113.5, Egypt 116.5, France 117.9, Morocco 116.3, Tunisia 115.4
WITH basket AS (
    SELECT country_name, month_date, SUM(avg_price_local) AS basket_cost
    FROM vw_bi_monthly_prices
    WHERE commodity_name IN ('Wheat flour','Semolina','Bread','Milk','Eggs','Sugar','Sunflower oil','Potatoes','Tomatoes','Chicken','Lentils')
    GROUP BY country_name, month_date
)
SELECT country_name, month_date,
       ROUND(basket_cost / FIRST_VALUE(basket_cost) OVER (PARTITION BY country_name ORDER BY month_date) * 100, 1) AS basket_index
FROM basket
ORDER BY country_name, month_date;

-- Q9. Market comparison: gap of each market to its country average (wheat flour, USD per kg)
WITH mk AS (
    SELECT country_name, market_name, AVG(price_usd_per_unit) AS avg_usd
    FROM vw_bi_price_observations
    WHERE commodity_name = 'Wheat flour'
    GROUP BY country_name, market_name
)
SELECT country_name, market_name, ROUND(avg_usd, 3) AS avg_usd_per_kg,
       ROUND((avg_usd / AVG(avg_usd) OVER (PARTITION BY country_name) - 1) * 100, 1) AS gap_vs_country_pct
FROM mk
ORDER BY country_name, market_name;

-- Q10. International indices: change between the first and last month.
--      Expected: Cereals +56.1, Dairy +33.9, Meat +24.1, Sugar +18.8, Vegetable oils -21.5
SELECT food_group,
       ROUND((MAX(index_value) FILTER (WHERE observation_date = (SELECT MAX(observation_date) FROM global_price_indices))
            / MAX(index_value) FILTER (WHERE observation_date = (SELECT MIN(observation_date) FROM global_price_indices)) - 1) * 100, 1) AS change_pct
FROM global_price_indices
GROUP BY food_group
ORDER BY change_pct DESC;

-- Q11. Largest price increases at market level between the first and the last month (local currency).
--      Expected first row: Sfax Retail Market, Milk, +35.69 (3.11 to 4.22)
WITH s AS (
    SELECT market_name, commodity_name,
           FIRST_VALUE(price_local) OVER (PARTITION BY market_name, commodity_name ORDER BY observation_date)      AS first_price,
           FIRST_VALUE(price_local) OVER (PARTITION BY market_name, commodity_name ORDER BY observation_date DESC) AS last_price
    FROM vw_bi_price_observations
)
SELECT DISTINCT market_name, commodity_name, ROUND((last_price - first_price) / first_price * 100, 2) AS change_pct
FROM s
ORDER BY change_pct DESC
LIMIT 5;
