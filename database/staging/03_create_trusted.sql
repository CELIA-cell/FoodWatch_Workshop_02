-- ============================================================
-- FoodWatch Workshop #02 - Couche TRUSTED (livrable 05)
-- Fichier : database/staging/03_create_trusted.sql
-- Principe : mêmes tables et mêmes règles que le Workshop #01,
--            mais dans le schéma "trusted", avec 2 colonnes d'audit
--            (batch_id, loaded_at). Ici, la base REFUSE les données invalides.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS trusted;

CREATE TABLE IF NOT EXISTS trusted.countries (
    country_id     INTEGER      PRIMARY KEY,
    country_name   VARCHAR(100) NOT NULL,
    currency_code  CHAR(3)      NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
    region         VARCHAR(100),
    batch_id       INTEGER      REFERENCES staging.load_batch(batch_id),
    loaded_at      TIMESTAMP    NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS trusted.commodities (
    commodity_id    INTEGER      PRIMARY KEY,
    commodity_name  VARCHAR(100) NOT NULL,
    category        VARCHAR(100) NOT NULL,
    unit            VARCHAR(30)  NOT NULL,
    batch_id        INTEGER      REFERENCES staging.load_batch(batch_id),
    loaded_at       TIMESTAMP    NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS trusted.markets (
    market_id    INTEGER      PRIMARY KEY,
    market_name  VARCHAR(150) NOT NULL,
    country_id   INTEGER      NOT NULL REFERENCES trusted.countries(country_id),
    market_type  VARCHAR(30)  NOT NULL,
    batch_id     INTEGER      REFERENCES staging.load_batch(batch_id),
    loaded_at    TIMESTAMP    NOT NULL DEFAULT now(),
    -- nécessaire pour la clé étrangère composite de price_observations
    CONSTRAINT uq_market_country UNIQUE (market_id, country_id)
);

CREATE TABLE IF NOT EXISTS trusted.price_observations (
    observation_id      BIGINT        PRIMARY KEY,
    country_id          INTEGER       NOT NULL REFERENCES trusted.countries(country_id),
    commodity_id        INTEGER       NOT NULL REFERENCES trusted.commodities(commodity_id),
    market_id           INTEGER       NOT NULL REFERENCES trusted.markets(market_id),
    observation_date    DATE          NOT NULL,
    price_local         NUMERIC(12,2) NOT NULL CHECK (price_local > 0),
    currency_code       CHAR(3)       NOT NULL,
    unit                VARCHAR(30)   NOT NULL,
    price_usd_per_unit  NUMERIC(12,4) NOT NULL CHECK (price_usd_per_unit > 0),
    price_type          VARCHAR(30)   NOT NULL,
    data_origin         VARCHAR(20)   NOT NULL DEFAULT 'SYNTHETIC',
    batch_id            INTEGER       REFERENCES staging.load_batch(batch_id),
    loaded_at           TIMESTAMP     NOT NULL DEFAULT now(),
    CONSTRAINT uq_obs_business_key UNIQUE (market_id, commodity_id, observation_date),
    -- le pays de l'observation doit être celui du marché
    CONSTRAINT fk_obs_market_country
        FOREIGN KEY (market_id, country_id) REFERENCES trusted.markets (market_id, country_id)
);

CREATE TABLE IF NOT EXISTS trusted.global_price_indices (
    index_observation_id  BIGINT        PRIMARY KEY,
    observation_date      DATE          NOT NULL,
    food_group            VARCHAR(100)  NOT NULL,
    index_value           NUMERIC(10,2) NOT NULL CHECK (index_value > 0),
    unit                  VARCHAR(30)   NOT NULL,
    data_origin           VARCHAR(20)   NOT NULL DEFAULT 'SYNTHETIC',
    batch_id              INTEGER       REFERENCES staging.load_batch(batch_id),
    loaded_at             TIMESTAMP     NOT NULL DEFAULT now(),
    CONSTRAINT uq_index_business_key UNIQUE (observation_date, food_group)
);

-- Mêmes index que le Workshop #01
CREATE INDEX IF NOT EXISTS idx_trusted_prices_date
    ON trusted.price_observations(observation_date);
CREATE INDEX IF NOT EXISTS idx_trusted_prices_country_commodity
    ON trusted.price_observations(country_id, commodity_id);
CREATE INDEX IF NOT EXISTS idx_trusted_prices_market
    ON trusted.price_observations(market_id);

-- Journal des erreurs de chargement staging -> trusted
-- (rempli par les procédures de l'étape suivante, via le bloc EXCEPTION)
CREATE TABLE IF NOT EXISTS trusted.load_error_log (
    error_id       SERIAL       PRIMARY KEY,
    batch_id       INTEGER      REFERENCES staging.load_batch(batch_id),
    table_name     VARCHAR(50)  NOT NULL,
    stg_id         BIGINT,                 -- ligne fautive dans staging
    sqlstate_code  VARCHAR(5),             -- ex. 23505 = doublon, 23503 = clé étrangère
    error_message  TEXT         NOT NULL,
    logged_at      TIMESTAMP    NOT NULL DEFAULT now()
);