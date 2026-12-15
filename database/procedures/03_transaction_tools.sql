-- ============================================================
-- FoodWatch Workshop #02 - Outils pour les démonstrations de transactions (tâche 07)
-- Fichier : database/procedures/03_transaction_tools.sql
-- ============================================================

-- Nombre de lignes dans chaque table trusted (pour comparer avant / après)
CREATE OR REPLACE FUNCTION trusted.fn_row_counts()
RETURNS TABLE (table_name TEXT, nb_lignes BIGINT) AS $$
BEGIN
    RETURN QUERY
    SELECT 'countries'::TEXT,          (SELECT count(*) FROM trusted.countries)
    UNION ALL SELECT 'commodities'::TEXT,        (SELECT count(*) FROM trusted.commodities)
    UNION ALL SELECT 'markets'::TEXT,            (SELECT count(*) FROM trusted.markets)
    UNION ALL SELECT 'price_observations'::TEXT, (SELECT count(*) FROM trusted.price_observations)
    UNION ALL SELECT 'load_error_log'::TEXT,     (SELECT count(*) FROM trusted.load_error_log);
END;
$$ LANGUAGE plpgsql;

-- Chargement STRICT = tout ou rien.
-- Appelle sp_load_all, puis compte les erreurs de CET appel.
-- Si elles dépassent p_max_errors : RAISE EXCEPTION => la transaction entière est annulée.
CREATE OR REPLACE PROCEDURE trusted.sp_load_all_strict(
    p_batch_id   INTEGER DEFAULT NULL,
    p_max_errors INTEGER DEFAULT 0
)
LANGUAGE plpgsql AS $$
DECLARE
    v_batch     INTEGER;
    v_last_err  INTEGER;
    v_errors    INTEGER;
BEGIN
    v_batch := COALESCE(p_batch_id,
                        (SELECT max(batch_id) FROM staging.load_batch WHERE status = 'SUCCESS'));
    v_last_err := COALESCE((SELECT max(error_id) FROM trusted.load_error_log), 0);

    CALL trusted.sp_load_all(v_batch);

    SELECT count(*) INTO v_errors FROM trusted.load_error_log WHERE error_id > v_last_err;

    IF v_errors > p_max_errors THEN
        RAISE EXCEPTION 'Chargement du batch % annulé : % erreurs (maximum autorisé : %)',
                        v_batch, v_errors, p_max_errors;
    END IF;
    RAISE NOTICE 'Chargement strict OK : % erreurs (maximum autorisé : %)', v_errors, p_max_errors;
END;
$$;