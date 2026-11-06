const pool = require('../db/pool');

const round = (value, digits = 2) =>
  value === null || value === undefined ? null : Math.round(value * 10 ** digits) / 10 ** digits;

// Small helper to build "WHERE a AND b" with numbered SQL parameters.
// Each template contains exactly one "?" that becomes $1, $2, ...
function makeFilter() {
  const params = [];
  const conditions = [];
  return {
    params,
    add(template, value) {
      params.push(value);
      const n = params.length;
      conditions.push(template.replace('?', () => '$' + n));
    },
    where() {
      return conditions.length ? 'WHERE ' + conditions.join(' AND ') : '';
    },
  };
}

// Filters on the monthly view (alias t) joined with commodities (alias c)
function monthlyFilter(f) {
  const q = makeFilter();
  if (f.country_id) q.add('t.country_id = ?', f.country_id);
  if (f.commodity_id) q.add('t.commodity_id = ?', f.commodity_id);
  if (f.category) q.add('c.category = ?', f.category);
  if (f.from) q.add("t.month_date >= date_trunc('month', ?::date)::date", f.from);
  if (f.to) q.add('t.month_date <= ?::date', f.to);
  return q;
}

// pct_change and volatility per commodity.
//  - pct_change: (last monthly average - first monthly average) / first * 100
//  - volatility: standard deviation of monthly % returns (local currency)
// Computed per country first (so currencies are never mixed), then averaged
// over the countries in scope.
async function getCommodityStats(f) {
  const q = monthlyFilter(f);
  const sql = `
    WITH monthly AS (
      SELECT t.country_id, t.commodity_id, t.month_date, t.avg_price_local,
             (t.avg_price_local / NULLIF(LAG(t.avg_price_local) OVER (
                PARTITION BY t.country_id, t.commodity_id ORDER BY t.month_date), 0) - 1) * 100
               AS monthly_return
      FROM vw_monthly_trends t
      JOIN commodities c ON c.commodity_id = t.commodity_id
      ${q.where()}
    ),
    per_country AS (
      SELECT country_id, commodity_id,
             (ARRAY_AGG(avg_price_local ORDER BY month_date))[1]      AS first_price,
             (ARRAY_AGG(avg_price_local ORDER BY month_date DESC))[1] AS last_price,
             STDDEV_SAMP(monthly_return) AS volatility,
             MIN(month_date) AS start_date,
             MAX(month_date) AS end_date
      FROM monthly
      GROUP BY country_id, commodity_id
    )
    SELECT c.commodity_id, c.commodity_name, c.category,
           AVG((pc.last_price - pc.first_price) / NULLIF(pc.first_price, 0) * 100) AS pct_change,
           AVG(pc.volatility) AS volatility,
           MIN(pc.start_date) AS start_date,
           MAX(pc.end_date) AS end_date
    FROM per_country pc
    JOIN commodities c ON c.commodity_id = pc.commodity_id
    GROUP BY c.commodity_id, c.commodity_name, c.category
    ORDER BY c.commodity_name`;
  const result = await pool.query(sql, q.params);
  return result.rows;
}

// KPI cards: average price, overall % change, top riser, most volatile commodity
async function getKpis(f) {
  const q = makeFilter();
  if (f.country_id) q.add('p.country_id = ?', f.country_id);
  if (f.commodity_id) q.add('p.commodity_id = ?', f.commodity_id);
  if (f.category) q.add('c.category = ?', f.category);
  if (f.from) q.add('p.observation_date >= ?::date', f.from);
  if (f.to) q.add('p.observation_date <= ?::date', f.to);

  const priceSql = `
    SELECT AVG(p.price_local)                AS avg_local,
           AVG(p.price_usd_per_unit)         AS avg_usd,
           COUNT(*)                          AS observation_count,
           COUNT(DISTINCT p.currency_code)   AS n_currencies,
           MIN(p.currency_code)              AS currency_code,
           COUNT(DISTINCT p.unit)            AS n_units,
           MIN(p.unit)                       AS unit
    FROM price_observations p
    JOIN commodities c ON c.commodity_id = p.commodity_id
    ${q.where()}`;

  const [priceResult, stats] = await Promise.all([pool.query(priceSql, q.params), getCommodityStats(f)]);
  const price = priceResult.rows[0];

  if (price.observation_count === 0) {
    return {
      avg_price: null, currency_code: null, unit: null, pct_change: null,
      start_date: null, end_date: null, top_riser: null, most_volatile: null,
      observation_count: 0,
    };
  }

  // One currency in scope -> local price; several countries -> USD per unit
  const singleCurrency = price.n_currencies === 1;
  const withChange = stats.filter((s) => s.pct_change !== null);
  const withVol = stats.filter((s) => s.volatility !== null);
  const top = withChange.reduce((a, b) => (a && a.pct_change >= b.pct_change ? a : b), null);
  const vol = withVol.reduce((a, b) => (a && a.volatility >= b.volatility ? a : b), null);
  const starts = stats.map((s) => s.start_date).sort();
  const ends = stats.map((s) => s.end_date).sort();

  return {
    avg_price: singleCurrency ? round(price.avg_local) : round(price.avg_usd, 4),
    currency_code: singleCurrency ? price.currency_code : 'USD',
    unit: price.n_units === 1 ? price.unit : null,
    pct_change: withChange.length
      ? round(withChange.reduce((sum, s) => sum + s.pct_change, 0) / withChange.length)
      : null,
    start_date: starts.length ? starts[0] : null,
    end_date: ends.length ? ends[ends.length - 1] : null,
    top_riser: top ? { commodity_name: top.commodity_name, pct_change: round(top.pct_change) } : null,
    most_volatile: vol ? { commodity_name: vol.commodity_name, volatility: round(vol.volatility) } : null,
    observation_count: price.observation_count,
  };
}

// Monthly average prices (one row per country, commodity and month)
async function getTrends(f) {
  const q = monthlyFilter(f);
  const sql = `
    SELECT t.month_date AS observation_date,
           t.country_id, co.country_name,
           t.commodity_id, c.commodity_name,
           ROUND(t.avg_price_local, 2) AS avg_price_local,
           co.currency_code,
           c.unit,
           ROUND(t.avg_price_usd_per_unit, 4) AS avg_price_usd_per_unit
    FROM vw_monthly_trends t
    JOIN countries co   ON co.country_id = t.country_id
    JOIN commodities c  ON c.commodity_id = t.commodity_id
    ${q.where()}
    ORDER BY t.country_id, t.commodity_id, t.month_date`;
  const result = await pool.query(sql, q.params);
  return result.rows;
}

// Average USD price per unit of one commodity in each country (comparable across currencies)
async function getCountryComparison(f) {
  const q = monthlyFilter(f);
  const sql = `
    SELECT co.country_id, co.country_name, co.currency_code, c.unit,
           ROUND(AVG(t.avg_price_usd_per_unit), 4) AS avg_price_usd_per_unit
    FROM vw_monthly_trends t
    JOIN countries co   ON co.country_id = t.country_id
    JOIN commodities c  ON c.commodity_id = t.commodity_id
    ${q.where()}
    GROUP BY co.country_id, co.country_name, co.currency_code, c.unit
    ORDER BY avg_price_usd_per_unit DESC`;
  const result = await pool.query(sql, q.params);
  return result.rows;
}

// Top commodities by % increase or by volatility
async function getCommodityRanking(f) {
  const metric = f.metric || 'increase';
  const limit = Math.min(parseInt(f.limit || '5', 10), 20);
  const field = metric === 'volatility' ? 'volatility' : 'pct_change';
  const stats = await getCommodityStats(f);
  return stats
    .filter((s) => s[field] !== null)
    .sort((a, b) => b[field] - a[field])
    .slice(0, limit)
    .map((s) => ({
      commodity_id: s.commodity_id,
      commodity_name: s.commodity_name,
      category: s.category,
      value: round(s[field]),
      metric,
    }));
}

// FAO-style international indices (synthetic)
async function getGlobalIndices(f) {
  const q = makeFilter();
  if (f.from) q.add('observation_date >= ?::date', f.from);
  if (f.to) q.add('observation_date <= ?::date', f.to);
  const sql = `
    SELECT observation_date, food_group, index_value
    FROM global_price_indices
    ${q.where()}
    ORDER BY observation_date, food_group`;
  const result = await pool.query(sql, q.params);
  return result.rows;
}

module.exports = { getKpis, getTrends, getCountryComparison, getCommodityRanking, getGlobalIndices };
