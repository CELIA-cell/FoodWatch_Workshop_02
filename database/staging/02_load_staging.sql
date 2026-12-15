-- ============================================================
-- FoodWatch Workshop #02 - Chargement des CSV KNIME dans staging
-- Fichier : database/staging/02_load_staging.sql
-- À lancer avec psql, DEPUIS LA RACINE DU PROJET (chemins relatifs).
-- (\copy est une commande psql : elle ne marche pas dans le Query Tool de pgAdmin)
-- ============================================================

-- Rechargement complet (pour l'instant) : on vide puis on recharge
TRUNCATE staging.stg_countries, staging.stg_commodities,
         staging.stg_markets,   staging.stg_price_observations
         RESTART IDENTITY;

-- Nouveau batch ; son id est gardé dans la variable psql :batch
INSERT INTO staging.load_batch (note)
VALUES ('Chargement des sorties KNIME (accepted + quarantine + rejected)')
RETURNING batch_id AS batch \gset

-- countries
\copy staging.stg_countries (country_id, country_name, currency_code, region, country_name_clean, currency_code_clean, region_clean, dq_status) FROM 'knime/outputs/countries/countries_accepted.csv' CSV HEADER ENCODING 'UTF8'
\copy staging.stg_countries (country_id, country_name, currency_code, region, country_name_clean, currency_code_clean, region_clean, dq_status) FROM 'knime/outputs/countries/countries_quarantine.csv' CSV HEADER ENCODING 'UTF8'
\copy staging.stg_countries (country_id, country_name, currency_code, region, country_name_clean, currency_code_clean, region_clean, dq_status) FROM 'knime/outputs/countries/countries_rejected.csv' CSV HEADER ENCODING 'UTF8'
UPDATE staging.stg_countries
   SET batch_id = :batch, source_file = 'countries_' || lower(dq_status) || '.csv'
 WHERE batch_id IS NULL;

-- commodities
\copy staging.stg_commodities (commodity_id, commodity_name, category, unit, commodity_name_clean, category_clean, unit_clean, dq_status) FROM 'knime/outputs/commodities/commodities_accepted.csv' CSV HEADER ENCODING 'UTF8'
\copy staging.stg_commodities (commodity_id, commodity_name, category, unit, commodity_name_clean, category_clean, unit_clean, dq_status) FROM 'knime/outputs/commodities/commodities_quarantine.csv' CSV HEADER ENCODING 'UTF8'
\copy staging.stg_commodities (commodity_id, commodity_name, category, unit, commodity_name_clean, category_clean, unit_clean, dq_status) FROM 'knime/outputs/commodities/commodities_rejected.csv' CSV HEADER ENCODING 'UTF8'
UPDATE staging.stg_commodities
   SET batch_id = :batch, source_file = 'commodities_' || lower(dq_status) || '.csv'
 WHERE batch_id IS NULL;

-- markets
\copy staging.stg_markets (market_id, market_name, country_id, market_type, market_name_clean, market_type_clean, country_name, dq_status) FROM 'knime/outputs/markets/markets_accepted.csv' CSV HEADER ENCODING 'UTF8'
\copy staging.stg_markets (market_id, market_name, country_id, market_type, market_name_clean, market_type_clean, country_name, dq_status) FROM 'knime/outputs/markets/markets_quarantine.csv' CSV HEADER ENCODING 'UTF8'
\copy staging.stg_markets (market_id, market_name, country_id, market_type, market_name_clean, market_type_clean, country_name, dq_status) FROM 'knime/outputs/markets/markets_rejected.csv' CSV HEADER ENCODING 'UTF8'
UPDATE staging.stg_markets
   SET batch_id = :batch, source_file = 'markets_' || lower(dq_status) || '.csv'
 WHERE batch_id IS NULL;

-- price_observations
\copy staging.stg_price_observations (unit, observation_date, data_origin, observation_id, country_id, commodity_id, market_id, price_local, currency_code, price_usd_per_unit, price_type, source_row_number, currency_code_clean, unit_clean, price_type_clean, observation_date_clean, dq_status, price_local_num, disposition_local, price_usd_num, disposition, rule_id, observation_date_parsed, date_disposition, country_id_right, country_currency_reference, country_disposition, country_rule_id, commodity_id_right, commodity_unit_reference, commodity_disposition, commodity_rule_id, market_id_right, market_country_reference, market_disposition, market_rule_id, duplicate_status, dq_status_1, dq_detail) FROM 'knime/outputs/price_observations/price_observations_accepted.csv' CSV HEADER ENCODING 'UTF8'
\copy staging.stg_price_observations (unit, observation_date, data_origin, observation_id, country_id, commodity_id, market_id, price_local, currency_code, price_usd_per_unit, price_type, source_row_number, currency_code_clean, unit_clean, price_type_clean, observation_date_clean, dq_status, price_local_num, disposition_local, price_usd_num, disposition, rule_id, observation_date_parsed, date_disposition, country_id_right, country_currency_reference, country_disposition, country_rule_id, commodity_id_right, commodity_unit_reference, commodity_disposition, commodity_rule_id, market_id_right, market_country_reference, market_disposition, market_rule_id, duplicate_status, dq_status_1, dq_detail) FROM 'knime/outputs/price_observations/price_observations_quarantine.csv' CSV HEADER ENCODING 'UTF8'
\copy staging.stg_price_observations (unit, observation_date, data_origin, observation_id, country_id, commodity_id, market_id, price_local, currency_code, price_usd_per_unit, price_type, source_row_number, currency_code_clean, unit_clean, price_type_clean, observation_date_clean, dq_status, price_local_num, disposition_local, price_usd_num, disposition, rule_id, observation_date_parsed, date_disposition, country_id_right, country_currency_reference, country_disposition, country_rule_id, commodity_id_right, commodity_unit_reference, commodity_disposition, commodity_rule_id, market_id_right, market_country_reference, market_disposition, market_rule_id, duplicate_status, dq_status_1, dq_detail) FROM 'knime/outputs/price_observations/price_observations_rejected.csv' CSV HEADER ENCODING 'UTF8'
UPDATE staging.stg_price_observations
   SET batch_id = :batch, source_file = 'price_observations_' || lower(dq_status_1) || '.csv'
 WHERE batch_id IS NULL;

UPDATE staging.load_batch SET finished_at = now(), status = 'SUCCESS' WHERE batch_id = :batch;

-- Contrôle : combien de lignes par table et par statut KNIME ?
SELECT 'countries' AS table_name, dq_status AS statut, count(*) FROM staging.stg_countries GROUP BY dq_status
UNION ALL SELECT 'commodities', dq_status, count(*) FROM staging.stg_commodities GROUP BY dq_status
UNION ALL SELECT 'markets', dq_status, count(*) FROM staging.stg_markets GROUP BY dq_status
UNION ALL SELECT 'price_observations', dq_status_1, count(*) FROM staging.stg_price_observations GROUP BY dq_status_1
ORDER BY 1, 2;