-- ============================================================
-- FoodWatch Workshop #02 - Fonctions (livrable 05)
-- Fichier : database/procedures/01_functions.sql
-- Cours utilisé : fonctions PL/pgSQL, bloc EXCEPTION, RETURNS TABLE
-- ============================================================

-- 1) Conversions SÛRES : texte -> type, ou NULL si la valeur est invalide.
--    (le bloc EXCEPTION attrape l'erreur de conversion au lieu de tout planter)
CREATE OR REPLACE FUNCTION staging.fn_to_int(p_text TEXT) RETURNS INTEGER AS $$
BEGIN
    RETURN trim(p_text)::INTEGER;
EXCEPTION WHEN OTHERS THEN
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION staging.fn_to_numeric(p_text TEXT) RETURNS NUMERIC AS $$
BEGIN
    RETURN trim(p_text)::NUMERIC;
EXCEPTION WHEN OTHERS THEN
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION staging.fn_to_date(p_text TEXT) RETURNS DATE AS $$
BEGIN
    RETURN trim(p_text)::DATE;
EXCEPTION WHEN OTHERS THEN
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- 2) Écriture d'une erreur dans le journal trusted.load_error_log
CREATE OR REPLACE FUNCTION trusted.fn_log_error(
    p_batch_id INTEGER, p_table TEXT, p_stg_id BIGINT, p_sqlstate TEXT, p_message TEXT
) RETURNS VOID AS $$
BEGIN
    INSERT INTO trusted.load_error_log (batch_id, table_name, stg_id, sqlstate_code, error_message)
    VALUES (p_batch_id, p_table, p_stg_id, p_sqlstate, p_message);
END;
$$ LANGUAGE plpgsql;

-- 3) Rapport d'un batch : combien de lignes acceptées par KNIME, chargées, en erreur ?
CREATE OR REPLACE FUNCTION trusted.fn_batch_report(p_batch_id INTEGER)
RETURNS TABLE (table_name TEXT, acceptees_staging BIGINT, chargees_trusted BIGINT, erreurs BIGINT) AS $$
BEGIN
    RETURN QUERY
    SELECT 'countries'::TEXT,
           (SELECT count(*) FROM staging.stg_countries WHERE batch_id = p_batch_id AND dq_status = 'ACCEPTED'),
           (SELECT count(*) FROM trusted.countries WHERE batch_id = p_batch_id),
           (SELECT count(*) FROM trusted.load_error_log WHERE batch_id = p_batch_id AND load_error_log.table_name = 'countries')
    UNION ALL
    SELECT 'commodities'::TEXT,
           (SELECT count(*) FROM staging.stg_commodities WHERE batch_id = p_batch_id AND dq_status = 'ACCEPTED'),
           (SELECT count(*) FROM trusted.commodities WHERE batch_id = p_batch_id),
           (SELECT count(*) FROM trusted.load_error_log WHERE batch_id = p_batch_id AND load_error_log.table_name = 'commodities')
    UNION ALL
    SELECT 'markets'::TEXT,
           (SELECT count(*) FROM staging.stg_markets WHERE batch_id = p_batch_id AND dq_status = 'ACCEPTED'),
           (SELECT count(*) FROM trusted.markets WHERE batch_id = p_batch_id),
           (SELECT count(*) FROM trusted.load_error_log WHERE batch_id = p_batch_id AND load_error_log.table_name = 'markets')
    UNION ALL
    SELECT 'price_observations'::TEXT,
           (SELECT count(*) FROM staging.stg_price_observations WHERE batch_id = p_batch_id AND dq_status_1 = 'ACCEPTED'),
           (SELECT count(*) FROM trusted.price_observations WHERE batch_id = p_batch_id),
           (SELECT count(*) FROM trusted.load_error_log WHERE batch_id = p_batch_id AND load_error_log.table_name = 'price_observations');
END;
$$ LANGUAGE plpgsql;