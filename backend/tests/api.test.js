// Integration tests for the FoodWatch API.
// Requires the server running (npm start) on a database restored with the seed data and views.
// Run: npm test    (optional: API_URL=http://localhost:5000/api)
const test = require('node:test');
const assert = require('node:assert/strict');

const BASE = process.env.API_URL || 'http://localhost:5000/api';

async function get(path) {
  const res = await fetch(BASE + path);
  return { status: res.status, body: await res.json() };
}

const near = (actual, expected, tolerance) =>
  assert.ok(Math.abs(actual - expected) <= tolerance, `${actual} is not within ${tolerance} of ${expected}`);

test('GET /health', async () => {
  const { status, body } = await get('/health');
  assert.equal(status, 200);
  assert.deepEqual(body, { status: 'ok' });
});

test('GET /filters returns the reference lists', async () => {
  const { status, body } = await get('/filters');
  assert.equal(status, 200);
  assert.equal(body.countries.length, 5);
  assert.equal(body.commodities.length, 20);
  assert.equal(body.date_min, '2022-01-01');
  assert.equal(body.date_max, '2026-02-01');
});

test('GET /kpis for Algeria', async () => {
  const { status, body } = await get('/kpis?country_id=1');
  assert.equal(status, 200);
  assert.equal(body.currency_code, 'DZD');
  assert.equal(body.observation_count, 2000);
  assert.equal(typeof body.avg_price, 'number');
  near(body.avg_price, 287.26, 0.05);
  near(body.pct_change, 13.85, 0.1);
  assert.equal(body.top_riser.commodity_name, 'Dry beans');
  assert.equal(body.most_volatile.commodity_name, 'Potatoes');
});

test('GET /kpis with no data returns nulls, not an error', async () => {
  const { status, body } = await get('/kpis?country_id=999');
  assert.equal(status, 200);
  assert.equal(body.observation_count, 0);
  assert.equal(body.avg_price, null);
  assert.equal(body.top_riser, null);
});

test('GET /trends returns one monthly point per month', async () => {
  const { status, body } = await get('/trends?country_id=1&commodity_id=1');
  assert.equal(status, 200);
  assert.equal(body.length, 50);
  assert.equal(body[0].observation_date, '2022-01-01');
  assert.equal(typeof body[0].avg_price_local, 'number');
  assert.equal(body[0].currency_code, 'DZD');
});

test('GET /country-comparison is in USD and sorted', async () => {
  const { status, body } = await get('/country-comparison?commodity_id=1');
  assert.equal(status, 200);
  assert.equal(body.length, 5);
  assert.equal(body[0].country_name, 'France');
  for (let i = 1; i < body.length; i++) {
    assert.ok(body[i - 1].avg_price_usd_per_unit >= body[i].avg_price_usd_per_unit);
  }
});

test('GET /commodity-ranking', async () => {
  const inc = await get('/commodity-ranking?country_id=1');
  assert.equal(inc.status, 200);
  assert.equal(inc.body.length, 5);
  assert.equal(inc.body[0].commodity_name, 'Dry beans');
  assert.equal(inc.body[0].metric, 'increase');

  const vol = await get('/commodity-ranking?country_id=1&metric=volatility&limit=3');
  assert.equal(vol.body.length, 3);
  assert.equal(vol.body[0].metric, 'volatility');
  assert.ok(vol.body[0].value >= vol.body[1].value);
});

test('GET /global-indices and date filter', async () => {
  const all = await get('/global-indices');
  assert.equal(all.status, 200);
  assert.equal(all.body.length, 250);
  const recent = await get('/global-indices?from=2025-01-01');
  assert.ok(recent.body.length > 0 && recent.body.length < 250);
});

test('Invalid parameters return 400 with an error message', async () => {
  const cases = [
    '/kpis?country_id=abc',
    '/kpis?country_id=1.5',
    '/trends?from=invalid-date',
    '/trends?from=2026-99-99',
    '/trends?from=2025-01-01&to=2024-01-01',
    '/kpis?country_id=1&country_id=2',
    '/country-comparison',
    '/commodity-ranking?metric=foo',
    '/commodity-ranking?limit=50',
  ];
  for (const path of cases) {
    const { status, body } = await get(path);
    assert.equal(status, 400, path);
    assert.equal(typeof body.error, 'string', path);
  }
});

test('Unknown route returns a JSON 404', async () => {
  const { status, body } = await get('/does-not-exist');
  assert.equal(status, 404);
  assert.equal(body.error, 'Not found');
});
