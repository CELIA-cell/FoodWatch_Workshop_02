const express = require('express');
const pool = require('../db/pool');
const filtersController = require('../controllers/filters.controller');
const analytics = require('../controllers/analytics.controller');
const { validateQuery, requireCommodity } = require('../middleware/validate');

const router = express.Router();

router.get('/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'ok' });
  } catch (e) {
    console.error(e.message);
    res.status(500).json({ error: 'Database error' });
  }
});

router.get('/filters', filtersController.getFilters);
router.get('/kpis', validateQuery, analytics.getKpis);
router.get('/trends', validateQuery, analytics.getTrends);
router.get('/country-comparison', validateQuery, requireCommodity, analytics.getCountryComparison);
router.get('/commodity-ranking', validateQuery, analytics.getCommodityRanking);
router.get('/global-indices', validateQuery, analytics.getGlobalIndices);

module.exports = router;
