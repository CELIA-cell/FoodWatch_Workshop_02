const filtersService = require('../services/filters.service');

async function getFilters(req, res) {
  try {
    res.json(await filtersService.getFilters());
  } catch (e) {
    console.error(e.message);
    res.status(500).json({ error: 'Database error' });
  }
}

module.exports = { getFilters };
