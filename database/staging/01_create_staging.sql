-- ============================================================
-- FoodWatch Workshop #02 - Couche STAGING (livrable 05)
-- Fichier : database/staging/01_create_staging.sql
-- Principe : staging = copie fidèle (tout en TEXT) des sorties KNIME,
--            + traçabilité (batch, fichier source, date de chargement).
--            Aucune contrainte métier ici : les erreurs doivent rester visibles.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS trusted;   -- rempli à l'étape suivante

-- Un "batch" = une exécution de chargement (utile pour Airflow et l'audit)
CREATE TABLE IF NOT EXISTS staging.load_batch (
    batch_id     SERIAL PRIMARY KEY,
    started_at   TIMESTAMP   NOT NULL DEFAULT now(),
    finished_at  TIMESTAMP,
    status       VARCHAR(10) NOT NULL DEFAULT 'RUNNING'
                 CHECK (status IN ('RUNNING', 'SUCCESS', 'FAILED')),
    note         TEXT
);

CREATE TABLE IF NOT EXISTS staging.stg_countries (
    stg_id                BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    country_id            TEXT,
    country_name          TEXT,
    currency_code         TEXT,
    region                TEXT,
    country_name_clean    TEXT,
    currency_code_clean   TEXT,
    region_clean          TEXT,
    dq_status             TEXT,
    batch_id              INTEGER REFERENCES staging.load_batch(batch_id),
    source_file           TEXT,
    loaded_at             TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS staging.stg_commodities (
    stg_id                BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    commodity_id          TEXT,
    commodity_name        TEXT,
    category              TEXT,
    unit                  TEXT,
    commodity_name_clean  TEXT,
    category_clean        TEXT,
    unit_clean            TEXT,
    dq_status             TEXT,
    batch_id              INTEGER REFERENCES staging.load_batch(batch_id),
    source_file           TEXT,
    loaded_at             TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS staging.stg_markets (
    stg_id                BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    market_id             TEXT,
    market_name           TEXT,
    country_id            TEXT,
    market_type           TEXT,
    market_name_clean     TEXT,
    market_type_clean     TEXT,
    country_name          TEXT,
    dq_status             TEXT,
    batch_id              INTEGER REFERENCES staging.load_batch(batch_id),
    source_file           TEXT,
    loaded_at             TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS staging.stg_price_observations (
    stg_id                      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    unit                        TEXT,
    observation_date            TEXT,
    data_origin                 TEXT,
    observation_id              TEXT,
    country_id                  TEXT,
    commodity_id                TEXT,
    market_id                   TEXT,
    price_local                 TEXT,
    currency_code               TEXT,
    price_usd_per_unit          TEXT,
    price_type                  TEXT,
    source_row_number           TEXT,
    currency_code_clean         TEXT,
    unit_clean                  TEXT,
    price_type_clean            TEXT,
    observation_date_clean      TEXT,
    dq_status                   TEXT,
    price_local_num             TEXT,
    disposition_local           TEXT,
    price_usd_num               TEXT,
    disposition                 TEXT,
    rule_id                     TEXT,
    observation_date_parsed     TEXT,
    date_disposition            TEXT,
    country_id_right            TEXT,
    country_currency_reference  TEXT,
    country_disposition         TEXT,
    country_rule_id             TEXT,
    commodity_id_right          TEXT,
    commodity_unit_reference    TEXT,
    commodity_disposition       TEXT,
    commodity_rule_id           TEXT,
    market_id_right             TEXT,
    market_country_reference    TEXT,
    market_disposition          TEXT,
    market_rule_id              TEXT,
    duplicate_status            TEXT,
    dq_status_1                 TEXT,   -- statut FINAL de KNIME (ACCEPTED / QUARANTINE / REJECTED)
    dq_detail                   TEXT,
    batch_id                    INTEGER REFERENCES staging.load_batch(batch_id),
    source_file                 TEXT,
    loaded_at                   TIMESTAMP NOT NULL DEFAULT now()
);