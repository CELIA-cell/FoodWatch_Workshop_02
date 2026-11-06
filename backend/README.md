# FoodWatch backend (owner: Aya)

Node.js + Express API on top of the PostgreSQL database `foodwatch`.
All data is SYNTHETIC. Endpoint details: `docs/api_contract.md`.

## 1. Requirements
- Node.js (see `.nvmrc`) and npm
- PostgreSQL 18 with the `foodwatch` database restored (see `database/README.md`), **including `database/views/views.sql`**

## 2. First-time setup
```
cd backend
npm install
```
Create `backend/.env` (never commit it):
```
PORT=5000
CORS_ORIGIN=http://localhost:5173
DATABASE_URL=postgresql://postgres:YOUR_PASSWORD@localhost:5432/foodwatch
```
Use your own PostgreSQL password. If it contains `@`, `#` or `/`, choose a simpler one (it is part of the URL).

## 3. Run
```
npm start          # node src/server.js
npm run dev        # restarts automatically when a file changes
```
Check it: open `http://localhost:5000/api/health` in the browser. You should see `{"status":"ok"}`.
Keep this terminal open while you use the dashboard. Restart the server after editing `.env`.

## 4. Quick tests (PowerShell)
```
Invoke-RestMethod http://localhost:5000/api/filters
Invoke-RestMethod "http://localhost:5000/api/kpis?country_id=1"
Invoke-RestMethod "http://localhost:5000/api/trends?country_id=1&commodity_id=1"
Invoke-RestMethod "http://localhost:5000/api/country-comparison?commodity_id=1"
Invoke-RestMethod "http://localhost:5000/api/commodity-ranking?country_id=1&metric=increase&limit=5"
Invoke-RestMethod "http://localhost:5000/api/global-indices?from=2024-01-01"
```
Add `| ConvertTo-Json -Depth 4` to see the full JSON. Postman or Thunder Client work too.

## 5. For the dashboard (Sara)
```js
const API = 'http://localhost:5000/api';
const res = await fetch(`${API}/trends?country_id=1&commodity_id=1`);
if (!res.ok) throw new Error((await res.json()).error);
const rows = await res.json();   // [{observation_date, avg_price_local, ...}]
```
- Build query strings with `URLSearchParams` and skip empty filters.
- On a 400, show the `error` message; on an empty list, show an "No data for this selection" state.
- Show `currency_code` and `unit` next to every price, and state that the data is synthetic.
- Use `avg_price_usd_per_unit` to compare countries and `avg_price_local` for one country over time.

## 6. For analytics and data quality (Celia, Hiba)
Your SQL runs directly on the database; the views `vw_monthly_trends` and `vw_country_comparison` (in `database/views/views.sql`) can be reused. The KPI formulas implemented by the API are in `docs/api_contract.md` (Definitions): please confirm or correct them in `analytics/kpi_definitions.md` so the dashboard and your report show the same numbers.

## 7. Code layout
```
src/
  server.js              starts the server
  app.js                 middleware and /api routes
  config/env.js          reads .env
  db/pool.js             PostgreSQL pool (numbers and dates returned as JSON-friendly values)
  routes/index.js        endpoint list
  middleware/validate.js query parameter validation (400 errors)
  controllers/           HTTP layer
  services/              SQL queries
```

## 8. Troubleshooting
| Message | Cause and fix |
|---|---|
| `Database error` on every call | Wrong `DATABASE_URL`, PostgreSQL stopped, or database not restored. The real cause is printed in the server terminal |
| `relation "vw_monthly_trends" does not exist` | Run `database/views/views.sql` on the `foodwatch` database |
| `password authentication failed` | Wrong password in `.env` |
| `EADDRINUSE` | Port already used: change `PORT` in `.env` (and tell Sara) |
| Browser blocks the call (CORS) | `CORS_ORIGIN` must equal the dashboard address (default `http://localhost:5173`) |
