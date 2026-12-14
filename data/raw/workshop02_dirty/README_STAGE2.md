# FoodWatch Workshop #02 — Stage 2 Raw Data Package

## Purpose
This package contains five separate dirty raw CSV tables corresponding to the five original Workshop #01 source tables. It is designed for KNIME profiling, cleaning, integration, validation, quarantine, and PostgreSQL staging exercises.

## Files and schemas
1. `countries_dirty.csv` — `country_id, country_name, currency_code, region` (original 4 columns)
2. `commodities_dirty.csv` — `commodity_id, commodity_name, category, unit` (original 4 columns)
3. `markets_dirty.csv` — `market_id, market_name, country_id, market_type` (original 4 columns)
4. `price_observations_dirty.csv` — `observation_id, country_id, commodity_id, market_id, observation_date, price_local, currency_code, unit, price_usd_per_unit, price_type, data_origin` (original 11 columns)
5. `global_price_indices_dirty.csv` — `index_observation_id, observation_date, food_group, index_value, unit, data_origin` (original 6 columns)
6. `defect_manifest.csv` — row-level issue inventory, source values, dirty values, and expected handling.

## Defect coverage
Across the five tables, deliberate cases include duplicate rows/keys, null required values, inconsistent text, invalid codes/units, invalid dates, non-positive prices, negative index values, outliers, orphan foreign keys, country-market mismatch, and a late-arriving correction.

## Safety and data handling
- The five original Workshop #01 CSV files are unchanged.
- These files are raw training inputs. Do not load them directly into the trusted production tables.
- Load raw fields as text (or use KNIME's tolerant parsing) so malformed values remain observable and are not silently coerced.
- Preserve raw source values and attach file/batch/row lineage in the staging layer.
- Correct only when an authoritative reference rule exists. Otherwise quarantine or flag for review.
- Outliers are flagged, not automatically deleted.
- A missing USD value must not be filled with an invented FX rate.
- A late-arriving record repeats an existing business key with a revised value; the pipeline needs an explicit correction/upsert policy.
- `defect_manifest.csv` row numbers refer to CSV line numbers, where the header is line 1. For appended duplicate/correction rows, the line number is based on the output CSV.

## Recommended KNIME result ports
- Accepted/standardized records
- Quarantined records (recoverable issues requiring review)
- Rejected records (invalid/unusable)
- Quality issue log (one row per issue)

Do not assume every issue has one universal treatment. For example, an outlier may be accepted with a warning depending on business policy.
