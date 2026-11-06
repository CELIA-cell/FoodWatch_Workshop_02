# FoodWatch - Team Workflow

## Project ownership

| Member | Main responsibility | Main folders |
|---|---|---|
| Sara | Dashboard frontend and UX | frontend/ |
| Aya | Database, SQL layer, backend and API | database/, backend/ |
| Celia | SQL analytics and business insights | analytics/ |
| Hiba | Data quality, methodology and documentation | data_quality/ |

## Git branches

- Sara: feature/sara-dashboard
- Aya: feature/aya-backend-api
- Celia: feature/celia-analytics
- Hiba: feature/hiba-data-quality

## Collaboration rules

1. The main branch contains integrated, working project code.
2. Each member works on their own feature branch.
3. Do not commit directly to main.
4. Pull the latest main before starting new work.
5. Commit related changes using clear commit messages.
6. Push your branch to GitHub regularly.
7. Open a pull request before merging into main.
8. Do not commit .env files, passwords, or API keys.
9. Do not silently change shared KPI definitions or API contracts.
10. Communicate changes that affect another member before merging them.

## Important shared interfaces

- Aya maintains the database schema and backend API.
- Celia documents the analytical queries and KPI definitions.
- Sara consumes the agreed API responses to build dashboard components.
- Hiba documents the data structure, validation rules, and limitations.

Changes to database columns, KPI formulas, or API response formats must be communicated to the affected members.
