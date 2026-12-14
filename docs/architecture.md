# Architecture

```mermaid
flowchart LR
    A["CSV files<br/>data/raw (synthetic)"] -->|"01 schema, 02 insert, 03 constraints"| B[("PostgreSQL 18<br/>tables")]
    B -->|"04 views"| C["SQL views<br/>monthly, BI-ready"]
    C -->|"SQLAlchemy / psycopg2"| D["Streamlit dashboard<br/>5 pages, filters"]
    B -.->|"06 analytical queries"| E["Analysts"]
    D --> F["Decision-maker"]
```

| Component | Role | Why |
|---|---|---|
| PostgreSQL | Stores data, enforces integrity (keys, checks, unique), runs the analytical SQL | Relational integrity and window functions |
| SQL views | Monthly aggregation defined once and reused | One source of truth for KPIs |
| Streamlit (Python) | Interactive dashboard reading the views directly | Python-only, reproducible from a ZIP, no separate server code |
| Verification script | Counts and checksums | Proves the database is rebuilt correctly |

Data flow: CSV, then SQL scripts load PostgreSQL, views prepare monthly series, the dashboard queries the views and computes KPIs, and the decision-maker filters and reads the results. Data model: see `docs/database_structure.md`.
Limits: local deployment, no authentication or caching beyond 10 minutes, synthetic data.
