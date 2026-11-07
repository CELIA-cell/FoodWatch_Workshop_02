-- Enforce that an observation's country matches its market's country
ALTER TABLE markets
  ADD CONSTRAINT uq_market_country UNIQUE (market_id, country_id);

ALTER TABLE price_observations
  ADD CONSTRAINT fk_obs_market_country
  FOREIGN KEY (market_id, country_id) REFERENCES markets (market_id, country_id);