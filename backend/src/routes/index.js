const express = require('express');
const pool = require('../db/pool');
const filtersController = require('../controllers/filters.controller');
const analyticsController = require('../controllers/analytics.controller');

const router = express.Router();

// Healthcheck
router.get('/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'ok' });
  } catch (e) {
    console.error(e.message);
    res.status(500).json({ error: 'Database error' });
  }
});

// Endpoints Day 1
router.get('/filters', filtersController.getFilters);

// Endpoints Day 2
router.get('/kpis', analyticsController.getKpis);
router.get('/trends', analyticsController.getTrends);
router.get('/country-comparison', analyticsController.getCountryComparison);

module.exports = router;
