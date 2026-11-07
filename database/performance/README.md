# Query performance and indexes (owner: Aya)

Goal: measure the heaviest API queries, add an index only if it is justified, and keep the evidence.

## How to run
1. In pgAdmin, open the Query Tool on `foodwatch` and run each query of `explain_analyze.sql` (twice, keep the 2nd time).
2. Fill the "Before" columns below (execution time and scan type: `Seq Scan`, `Index Scan`, `Bitmap Heap Scan`...).
3. Run `indexes.sql`, then run `explain_analyze.sql` again and fill the "After" columns.
4. **Decision rule:** keep the index only if the plan uses it and the time improves clearly. With 10,000 rows PostgreSQL may keep choosing a sequential scan because the table is tiny. If so, drop the index (command at the end of `indexes.sql`) and report it honestly.
5. Optional: run `scale_test.sql` (1,000,000-row copy). It shows what the index brings when the data grows 100 times.

Save a screenshot or the text of each plan (before and after) for the presentation.

## Results (to fill in)

| Query | Endpoint | Before: time / scan | After: time / scan | Kept? |
|---|---|---|---|---|
| Q1 prices by country and period | `/kpis` | | | |
| Q2 statistics (view + `LAG`) | `/kpis`, `/commodity-ranking` | | | |
| Q3 country comparison | `/country-comparison` | | | |
| Q4 monthly trend | `/trends` | | | |
| Scale test (1M rows) | none | | | |

## Conclusion (to write after the measurements)
Write 3 or 4 sentences: which query is the slowest, what the plan shows, whether the index helped at 10,000 rows, and what happened at 1,000,000 rows.

## For the "Open issues" slide (problem, approach, justification)
| Issue | Potential problem and impact | Approach | Justification |
|---|---|---|---|
| Query performance | The statistics query reads the whole monthly view; with real FAO data (millions of rows) the dashboard would slow down | Composite index on (country, commodity, date); materialised view for the monthly aggregation, refreshed after each data load | Filters in the API are always on these columns; the monthly aggregate is reused by every endpoint |
| Data quality | The synthetic dataset has no missing values or duplicates; real data would | Cleaning step in SQL (`NULLIF`, `COALESCE`, de-duplication with `ROW_NUMBER()`) and validation checks before loading | Keeps KPIs reliable and the process repeatable |
| Data integration | Real sources use different units, currencies and market names | Mapping tables and a unit/currency conversion step | One consistent model for all sources |
| Comparability | Fixed illustrative exchange rates | Load dated exchange rates from an official source | Country comparisons follow actual rates |

(Keep only the rows you can defend with the project's evidence.)
