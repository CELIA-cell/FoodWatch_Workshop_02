-- Verification of the database. Every row of the first result must show status OK.
-- Expected values come from the original CSV files. Use the same numbers to check the BI import.

SELECT check_name, actual, expected,
       CASE WHEN ABS(actual - expected) <= 0.01 THEN 'OK' ELSE 'MISMATCH' END AS status
FROM (
    SELECT 'rows: price_observations' AS check_name, (SELECT count(*) FROM price_observations)::numeric AS actual, 10000::numeric AS expected
    UNION ALL SELECT 'rows: countries',            (SELECT count(*) FROM countries),            5
    UNION ALL SELECT 'rows: commodities',          (SELECT count(*) FROM commodities),          20
    UNION ALL SELECT 'rows: markets',              (SELECT count(*) FROM markets),              10
    UNION ALL SELECT 'rows: global_price_indices', (SELECT count(*) FROM global_price_indices), 250
    UNION ALL SELECT 'rows per country: min',      (SELECT min(n) FROM (SELECT count(*) AS n FROM price_observations GROUP BY country_id) s), 2000
    UNION ALL SELECT 'rows per country: max',      (SELECT max(n) FROM (SELECT count(*) AS n FROM price_observations GROUP BY country_id) s), 2000
    UNION ALL SELECT 'orphans: markets without country', (SELECT count(*) FROM markets m LEFT JOIN countries c USING (country_id) WHERE c.country_id IS NULL), 0
    UNION ALL SELECT 'orphans: observations without commodity', (SELECT count(*) FROM price_observations p LEFT JOIN commodities c USING (commodity_id) WHERE c.commodity_id IS NULL), 0
    UNION ALL SELECT 'orphans: observations without market', (SELECT count(*) FROM price_observations p LEFT JOIN markets m USING (market_id) WHERE m.market_id IS NULL), 0
    UNION ALL SELECT 'inconsistent: observation country <> market country', (SELECT count(*) FROM price_observations p JOIN markets m USING (market_id) WHERE p.country_id <> m.country_id), 0
    UNION ALL SELECT 'inconsistent: unit <> commodity unit', (SELECT count(*) FROM price_observations p JOIN commodities c USING (commodity_id) WHERE p.unit <> c.unit), 0
    UNION ALL SELECT 'inconsistent: currency <> country currency', (SELECT count(*) FROM price_observations p JOIN countries c USING (country_id) WHERE p.currency_code <> c.currency_code), 0
    UNION ALL SELECT 'duplicates: market, commodity, month', (SELECT count(*) FROM (SELECT 1 FROM price_observations GROUP BY market_id, commodity_id, observation_date HAVING count(*) > 1) d), 0
    UNION ALL SELECT 'checksum: sum of price_local (all currencies)', (SELECT ROUND(SUM(price_local), 2) FROM price_observations), 821059.87
    UNION ALL SELECT 'checksum: sum of price_usd_per_unit', (SELECT ROUND(SUM(price_usd_per_unit), 2) FROM price_observations), 23721.40
    UNION ALL SELECT 'checksum: average price_usd_per_unit', (SELECT ROUND(AVG(price_usd_per_unit), 4) FROM price_observations), 2.3721
    UNION ALL SELECT 'checksum: sum of index_value', (SELECT SUM(index_value) FROM global_price_indices), 29706.15
    UNION ALL SELECT 'view: vw_monthly_trends rows',        (SELECT count(*) FROM vw_monthly_trends), 5000
    UNION ALL SELECT 'view: vw_bi_monthly_prices rows',     (SELECT count(*) FROM vw_bi_monthly_prices), 5000
    UNION ALL SELECT 'view: vw_bi_price_observations rows', (SELECT count(*) FROM vw_bi_price_observations), 10000
) checks;

-- Period covered (expected: 2022-01-01 and 2026-02-01)
SELECT min(observation_date) AS first_date, max(observation_date) AS last_date FROM price_observations;

-- Per country: compare these figures with the BI tool
-- Expected: 2000 rows each; average local price Algeria 287.26, Egypt 89.86, France 2.98,
--           Morocco 23.35, Tunisia 7.09; average USD price 2.13, 1.87, 3.24, 2.33, 2.29
SELECT co.country_name,
       count(*)                              AS observations,
       ROUND(AVG(p.price_local), 2)          AS avg_price_local,
       ROUND(AVG(p.price_usd_per_unit), 2)   AS avg_price_usd
FROM price_observations p
JOIN countries co USING (country_id)
GROUP BY co.country_name
ORDER BY co.country_name;

-- Per category (expected: Bakery 500, Cereals 2000, Dairy 1000, Fruits 500, Meat 1000,
--                         Oils 1000, Other essentials 500, Pulses 1500, Vegetables 2000)
SELECT c.category, count(*) AS observations
FROM price_observations p
JOIN commodities c USING (commodity_id)
GROUP BY c.category
ORDER BY c.category;
