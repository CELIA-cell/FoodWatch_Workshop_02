const pool = require('../db/pool');

async function getFilters() {
  const countries = await pool.query(
    'SELECT country_id, country_name, currency_code FROM countries ORDER BY country_name'
  );
  const commodities = await pool.query(
    'SELECT commodity_id, commodity_name, category, unit FROM commodities ORDER BY commodity_name'
  );
  const categories = await pool.query(
    'SELECT DISTINCT category FROM commodities ORDER BY category'
  );
  const dates = await pool.query(
    `SELECT to_char(min(observation_date), 'YYYY-MM-DD') AS date_min,
            to_char(max(observation_date), 'YYYY-MM-DD') AS date_max
     FROM price_observations`
  );
  return {
    countries: countries.rows,
    commodities: commodities.rows,
    categories: categories.rows.map((r) => r.category),
    date_min: dates.rows[0].date_min,
    date_max: dates.rows[0].date_max,
  };
}

module.exports = { getFilters };
