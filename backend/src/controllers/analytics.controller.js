const analyticsService = require('../services/analytics.service');

async function getKpis(req, res) {
  try {
    const data = await analyticsService.getKpis(req.query);
    res.json(data);
  } catch (e) {
    console.error(e.message);
    res.status(500).json({ error: 'Database error' });
  }
}

async function getTrends(req, res) {
  try {
    const data = await analyticsService.getTrends(req.query);
    res.json(data);
  } catch (e) {
    console.error(e.message);
    res.status(500).json({ error: 'Database error' });
  }
}

async function getCountryComparison(req, res) {
  try {
    const { commodity_id } = req.query;
    if (!commodity_id) {
      return res.status(400).json({ error: 'commodity_id parameter is required' });
    }
    const data = await analyticsService.getCountryComparison(commodity_id);
    res.json(data);
  } catch (e) {
    console.error(e.message);
    res.status(500).json({ error: 'Database error' });
  }
}

module.exports = { getKpis, getTrends, getCountryComparison };