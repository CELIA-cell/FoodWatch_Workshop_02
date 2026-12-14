# FoodWatch: Food Price Monitoring and Affordability Analytics

Workshop #01, Advanced Database Systems (ESI), group 2CS SID G2: Chacal Celia, Cheraitia Sara, Mahmoudi Hiba, Aouichat Ayeterrahmane.
**All data in this project is SYNTHETIC** (teaching dataset). Results describe the generated data, not real prices or real household affordability.

**Problem.** Which essential food commodities show significant price increases or volatility, and where should monitoring or affordability measures be prioritised?
**Solution.** A PostgreSQL database (5 tables, 4 views), 10 analytical SQL queries, and an interactive Python (Streamlit) dashboard with 5 pages that reads the database live.

## Archive contents (mapped to the submission requirements)
```
README.md                         5. this file
presentation/                     1. executive presentation (PPTX)
  FoodWatch_Presentation.pptx       main presentation (the 8 required sections)
  FoodWatch_Project_Journey.pptx    the project from start to finish, and why Streamlit
database/                         2. PostgreSQL database and SQL scripts (run in numeric order)
  01_schema.sql                     schema creation: 5 tables, keys, checks, indexes
  02_insert_data.sql                data insertion: 10,000 / 5 / 20 / 10 / 250 rows, no file paths
  02b_load_data_copy.sql            optional alternative loader for psql (\copy from data/raw)
  03_constraints.sql                composite foreign key (market country = observation country)
  04_views.sql                      analytical and BI-ready views
  05_indexes.sql                    optional extra index
  06_analytical_queries.sql         all analytical queries (Q1 to Q10) with expected results
  07_verification.sql               checks: every line must say OK
  08_bi_reader.sql                  optional read-only database account
  09_export_for_bi.sql              optional CSV export of the flat tables
  README.md                         database notes
data/raw/                         the 5 original CSV files (data source) and data/README.md
dashboard/                        3. dashboard source code
  app.py, data.py, check_db.py      Streamlit application and data layer
  requirements.txt                  Python dependencies
  .env.example                      configuration example
.streamlit/config.toml            dashboard theme
ai_comparison/                    4. AI comparison evidence
  01_tool_and_prompt.md             AI tool name and exact prompt
  ai_generated_dashboard.html       the generated dashboard
  02_critical_comparison.md         critical comparison with our dashboard
docs/                             architecture, data model, data dictionary, KPI definitions,
                                  business questions, findings, quality report, methodology
```

## 1. Requirements
- PostgreSQL 15 or later (tested with 18) and pgAdmin. Keep the password of the `postgres` user.
- Python 3.11 or 3.12 (python.org, tick "Add to PATH").

## 2. Set up the database and run the SQL scripts
1. In pgAdmin: right-click Databases, Create, Database, name it `foodwatch`.
2. Open the Query Tool on `foodwatch`. For each file below, open it with the folder icon and run it with F5, in this order:
   `database/01_schema.sql`, `database/02_insert_data.sql` (about 1 minute), `database/03_constraints.sql`, `database/04_views.sql`.
3. Run `database/07_verification.sql`: every row of the first result must show **OK**.
4. Run `database/06_analytical_queries.sql` query by query (select one query, press F5). The expected results are written in the comments.

Command-line alternative, from the folder that contains this README:
```
psql -U postgres -c "CREATE DATABASE foodwatch"
psql -U postgres -d foodwatch -f database/01_schema.sql
psql -U postgres -d foodwatch -f database/02_insert_data.sql
psql -U postgres -d foodwatch -f database/03_constraints.sql
psql -U postgres -d foodwatch -f database/04_views.sql
psql -U postgres -d foodwatch -f database/07_verification.sql
```

## 3. Install the dependencies
From the folder that contains this README:
```
python -m pip install -r dashboard/requirements.txt
```

## 4. Configure the database connection
Windows: `copy dashboard\.env.example dashboard\.env`   (macOS or Linux: `cp dashboard/.env.example dashboard/.env`)
Open `dashboard/.env` and replace YOUR_PASSWORD:
```
DATABASE_URL=postgresql://postgres:YOUR_PASSWORD@localhost:5432/foodwatch
```
Test the connection: `python dashboard/check_db.py`. The 7 lines must all say OK.
(Optional, without PostgreSQL: set the environment variable `FOODWATCH_SOURCE=csv` to run on `data/raw`.)

## 5. Run the dashboard
```
python -m streamlit run dashboard/app.py
```
It opens http://localhost:8501. Pages: Overview, Price trends, Commodities and volatility, Countries and markets, Affordability. The sidebar shows the data source (PostgreSQL) and a live row-count check. Run the command from the folder that contains `.streamlit/` so the theme applies.

## 6. Reproduce the whole solution
Follow sections 2 to 5 in order on a clean machine. The figures in `docs/findings.md` and in the comments of `database/06_analytical_queries.sql` must match what you see.

## Troubleshooting
| Problem | Fix |
|---|---|
| `password authentication failed` | Wrong password in `dashboard/.env` |
| `relation "vw_bi_monthly_prices" does not exist` | Run `database/04_views.sql` on the `foodwatch` database |
| `connection refused` | PostgreSQL not running, or another port: run `SHOW port;` in pgAdmin and change it in `DATABASE_URL` |
| `No module named ...` | Run step 3 with the same Python that runs the dashboard (`python -m pip ...`) |
| Colours look wrong | Run the command from the folder that contains `.streamlit/`, then press Ctrl+F5 |

## Documentation
`docs/architecture.md`, `database_structure.md`, `data_dictionary.md`, `kpi_definitions.md`, `business_questions.md`, `findings.md`, `quality_report.md`, `methodology.md`.
