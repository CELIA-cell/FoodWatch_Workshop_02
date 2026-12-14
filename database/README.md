# Database notes

PostgreSQL, database name `foodwatch`. All data is SYNTHETIC. Run the numbered scripts in order (see the main README):
`01_schema.sql`, `02_insert_data.sql`, `03_constraints.sql`, `04_views.sql`, then `07_verification.sql` (all OK) and `06_analytical_queries.sql`.

Optional: `02b_load_data_copy.sql` (psql only, loads `data/raw`), `05_indexes.sql`, `08_bi_reader.sql` (read-only account), `09_export_for_bi.sql` (CSV export).

Tables, keys and views: `docs/database_structure.md`. Column meanings: `docs/data_dictionary.md`.
