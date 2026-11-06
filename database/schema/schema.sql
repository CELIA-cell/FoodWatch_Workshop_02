-- FoodWatch PostgreSQL starter schema
-- All supplied data are synthetic teaching data.
CREATE TABLE countries (
    country_id INTEGER PRIMARY KEY,
    country_name VARCHAR(100) NOT NULL,
    currency_code CHAR(3) NOT NULL,
    region VARCHAR(100)
);

CREATE TABLE commodities (
    commodity_id INTEGER PRIMARY KEY,
    commodity_name VARCHAR(100) NOT NULL,
    category VARCHAR(100) NOT NULL,
    unit VARCHAR(30) NOT NULL
);

CREATE TABLE markets (
    market_id INTEGER PRIMARY KEY,
    market_name VARCHAR(150) NOT NULL,
    country_id INTEGER NOT NULL REFERENCES countries(country_id),
    market_type VARCHAR(30) NOT NULL
);

CREATE TABLE price_observations (
    observation_id BIGINT PRIMARY KEY,
    country_id INTEGER NOT NULL REFERENCES countries(country_id),
    commodity_id INTEGER NOT NULL REFERENCES commodities(commodity_id),
    market_id INTEGER NOT NULL REFERENCES markets(market_id),
    observation_date DATE NOT NULL,
    price_local NUMERIC(12,2) NOT NULL CHECK (price_local > 0),
    currency_code CHAR(3) NOT NULL,
    unit VARCHAR(30) NOT NULL,
    price_usd_per_unit NUMERIC(12,4) NOT NULL CHECK (price_usd_per_unit > 0),
    price_type VARCHAR(30) NOT NULL,
    data_origin VARCHAR(20) NOT NULL DEFAULT 'SYNTHETIC',
    UNIQUE (market_id, commodity_id, observation_date)
);

CREATE TABLE global_price_indices (
    index_observation_id BIGINT PRIMARY KEY,
    observation_date DATE NOT NULL,
    food_group VARCHAR(100) NOT NULL,
    index_value NUMERIC(10,2) NOT NULL CHECK (index_value > 0),
    unit VARCHAR(30) NOT NULL,
    data_origin VARCHAR(20) NOT NULL DEFAULT 'SYNTHETIC',
    UNIQUE (observation_date, food_group)
);

CREATE INDEX idx_prices_date ON price_observations(observation_date);
CREATE INDEX idx_prices_country_commodity ON price_observations(country_id, commodity_id);
CREATE INDEX idx_prices_market ON price_observations(market_id);
