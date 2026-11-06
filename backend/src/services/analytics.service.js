const pool = require('../db/pool');

// Récupère le prix moyen, la volatilité et le nombre total d'observations selon les filtres
async function getKpis(filters) {
  const { country_id, commodity_id, from, to } = filters;
  
  let query = `
    SELECT 
      ROUND(AVG(price_local)::numeric, 2) AS avg_price,
      ROUND(STDDEV(price_local)::numeric, 2) AS volatility,
      COUNT(*)::int AS total_records
    FROM price_observations
    WHERE 1=1
  `;
  const params = [];

  if (country_id) {
    params.push(country_id);
    query += ` AND country_id = $${params.length}`;
  }
  if (commodity_id) {
    params.push(commodity_id);
    query += ` AND commodity_id = $${params.length}`;
  }
  if (from) {
    params.push(from);
    query += ` AND observation_date >= $${params.length}`;
  }
  if (to) {
    params.push(to);
    query += ` AND observation_date <= $${params.length}`;
  }

  const result = await pool.query(query, params);
  return result.rows[0];
}

// Récupère les prix dans le temps pour afficher la courbe d'évolution
async function getTrends(filters) {
  const { country_id, commodity_id, from, to } = filters;
  
  let query = `
    SELECT 
      to_char(observation_date, 'YYYY-MM-DD') AS date,
      price_local
    FROM price_observations
    WHERE 1=1
  `;
  const params = [];

  if (country_id) {
    params.push(country_id);
    query += ` AND country_id = $${params.length}`;
  }
  if (commodity_id) {
    params.push(commodity_id);
    query += ` AND commodity_id = $${params.length}`;
  }
  if (from) {
    params.push(from);
    query += ` AND observation_date >= $${params.length}`;
  }
  if (to) {
    params.push(to);
    query += ` AND observation_date <= $${params.length}`;
  }

  query += ` ORDER BY observation_date ASC`;

  const result = await pool.query(query, params);
  return result.rows;
}

// Compare le prix moyen d'un produit entre les différents pays
async function getCountryComparison(commodity_id) {
  const query = `
    SELECT country_name, currency_code, avg_price_local
    FROM vw_country_comparison
    WHERE commodity_id = $1
    ORDER BY avg_price_local DESC
  `;
  const result = await pool.query(query, [commodity_id]);
  return result.rows;
}

module.exports = { getKpis, getTrends, getCountryComparison };
