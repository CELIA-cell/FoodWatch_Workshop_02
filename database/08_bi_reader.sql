-- Read-only account for the BI tool (so the dashboard can never modify the data).
-- Run as the postgres user, connected to the `foodwatch` database.
-- Local classroom use only: choose another password if the database is ever shared.
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'bi_reader') THEN
        CREATE ROLE bi_reader LOGIN PASSWORD 'bi_reader_pw';
    END IF;
END
$$;

GRANT CONNECT ON DATABASE foodwatch TO bi_reader;
GRANT USAGE ON SCHEMA public TO bi_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO bi_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO bi_reader;
