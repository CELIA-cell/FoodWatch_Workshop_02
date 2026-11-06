-- 1. Vue pour la comparaison des prix par pays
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

-- 2. Vue pour les tendances mensuelles
CREATE OR REPLACE VIEW vw_monthly_trends AS
SELECT 
    country_id,
    commodity_id,
    to_char(observation_date, 'YYYY-MM-01')::date AS month_date,
    ROUND(AVG(price_local)::numeric, 2) AS avg_price_local
FROM price_observations
GROUP BY country_id, commodity_id, to_char(observation_date, 'YYYY-MM-01');
