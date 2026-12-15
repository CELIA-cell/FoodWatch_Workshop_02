-- ============================================================
-- FoodWatch Workshop #02 - Procédures staging -> trusted (livrable 05)
-- Fichier : database/procedures/02_procedures.sql
-- Principe : on lit les lignes ACCEPTED de staging, ligne par ligne.
--   Chaque INSERT est dans son propre bloc BEGIN ... EXCEPTION :
--   si la base refuse une ligne (NOT NULL, FK, CHECK, doublon...), SEULE cette
--   ligne est annulée et écrite dans trusted.load_error_log ; le reste continue.
-- Les procédures ne font NI COMMIT NI ROLLBACK : c'est l'appelant qui décide
--   (c'est ce que tu démontreras dans la tâche #07).
-- ============================================================

CREATE OR REPLACE PROCEDURE trusted.sp_load_countries(p_batch_id INTEGER)
LANGUAGE plpgsql AS $$
DECLARE
    r      RECORD;
    v_ok   INTEGER := 0;
    v_err  INTEGER := 0;
BEGIN
    FOR r IN SELECT * FROM staging.stg_countries
              WHERE batch_id = p_batch_id AND dq_status = 'ACCEPTED'
              ORDER BY stg_id
    LOOP
        BEGIN
            INSERT INTO trusted.countries (country_id, country_name, currency_code, region, batch_id)
            VALUES (staging.fn_to_int(r.country_id), r.country_name_clean,
                    r.currency_code_clean, r.region_clean, p_batch_id);
            v_ok := v_ok + 1;
        EXCEPTION WHEN OTHERS THEN
            v_err := v_err + 1;
            PERFORM trusted.fn_log_error(p_batch_id, 'countries', r.stg_id, SQLSTATE, SQLERRM);
        END;
    END LOOP;
    RAISE NOTICE 'countries          : % chargées, % en erreur', v_ok, v_err;
END;
$$;

CREATE OR REPLACE PROCEDURE trusted.sp_load_commodities(p_batch_id INTEGER)
LANGUAGE plpgsql AS $$
DECLARE
    r      RECORD;
    v_ok   INTEGER := 0;
    v_err  INTEGER := 0;
BEGIN
    FOR r IN SELECT * FROM staging.stg_commodities
              WHERE batch_id = p_batch_id AND dq_status = 'ACCEPTED'
              ORDER BY stg_id
    LOOP
        BEGIN
            INSERT INTO trusted.commodities (commodity_id, commodity_name, category, unit, batch_id)
            VALUES (staging.fn_to_int(r.commodity_id), r.commodity_name_clean,
                    r.category_clean, r.unit_clean, p_batch_id);
            v_ok := v_ok + 1;
        EXCEPTION WHEN OTHERS THEN
            v_err := v_err + 1;
            PERFORM trusted.fn_log_error(p_batch_id, 'commodities', r.stg_id, SQLSTATE, SQLERRM);
        END;
    END LOOP;
    RAISE NOTICE 'commodities        : % chargées, % en erreur', v_ok, v_err;
END;
$$;

CREATE OR REPLACE PROCEDURE trusted.sp_load_markets(p_batch_id INTEGER)
LANGUAGE plpgsql AS $$
DECLARE
    r      RECORD;
    v_ok   INTEGER := 0;
    v_err  INTEGER := 0;
BEGIN
    FOR r IN SELECT * FROM staging.stg_markets
              WHERE batch_id = p_batch_id AND dq_status = 'ACCEPTED'
              ORDER BY stg_id
    LOOP
        BEGIN
            INSERT INTO trusted.markets (market_id, market_name, country_id, market_type, batch_id)
            VALUES (staging.fn_to_int(r.market_id), r.market_name_clean,
                    staging.fn_to_int(r.country_id), r.market_type_clean, p_batch_id);
            v_ok := v_ok + 1;
        EXCEPTION WHEN OTHERS THEN
            v_err := v_err + 1;
            PERFORM trusted.fn_log_error(p_batch_id, 'markets', r.stg_id, SQLSTATE, SQLERRM);
        END;
    END LOOP;
    RAISE NOTICE 'markets            : % chargées, % en erreur', v_ok, v_err;
END;
$$;

CREATE OR REPLACE PROCEDURE trusted.sp_load_price_observations(p_batch_id INTEGER)
LANGUAGE plpgsql AS $$
DECLARE
    r      RECORD;
    v_ok   INTEGER := 0;
    v_err  INTEGER := 0;
BEGIN
    FOR r IN SELECT * FROM staging.stg_price_observations
              WHERE batch_id = p_batch_id AND dq_status_1 = 'ACCEPTED'
              ORDER BY stg_id
    LOOP
        BEGIN
            INSERT INTO trusted.price_observations
                (observation_id, country_id, commodity_id, market_id, observation_date,
                 price_local, currency_code, unit, price_usd_per_unit, price_type,
                 data_origin, batch_id)
            VALUES (r.observation_id::BIGINT,
                    staging.fn_to_int(r.country_id),
                    staging.fn_to_int(r.commodity_id),
                    staging.fn_to_int(r.market_id),
                    staging.fn_to_date(r.observation_date_parsed),
                    staging.fn_to_numeric(r.price_local_num),
                    r.currency_code_clean,
                    r.unit_clean,
                    staging.fn_to_numeric(r.price_usd_num),
                    r.price_type_clean,
                    COALESCE(r.data_origin, 'SYNTHETIC'),
                    p_batch_id);
            v_ok := v_ok + 1;
        EXCEPTION WHEN OTHERS THEN
            v_err := v_err + 1;
            PERFORM trusted.fn_log_error(p_batch_id, 'price_observations', r.stg_id, SQLSTATE, SQLERRM);
        END;
    END LOOP;
    RAISE NOTICE 'price_observations : % chargées, % en erreur', v_ok, v_err;
END;
$$;

-- Procédure principale : appelle les 4 chargements dans l'ordre des clés étrangères
-- (pays -> produits -> marchés -> observations).
-- Sans paramètre, elle prend le dernier batch de staging chargé avec succès.
CREATE OR REPLACE PROCEDURE trusted.sp_load_all(p_batch_id INTEGER DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_batch INTEGER;
BEGIN
    v_batch := COALESCE(p_batch_id,
                        (SELECT max(batch_id) FROM staging.load_batch WHERE status = 'SUCCESS'));
    IF v_batch IS NULL THEN
        RAISE EXCEPTION 'Aucun batch staging disponible : lance d''abord 02_load_staging.sql';
    END IF;

    RAISE NOTICE '--- Chargement staging -> trusted, batch % ---', v_batch;
    CALL trusted.sp_load_countries(v_batch);
    CALL trusted.sp_load_commodities(v_batch);
    CALL trusted.sp_load_markets(v_batch);
    CALL trusted.sp_load_price_observations(v_batch);
END;
$$;