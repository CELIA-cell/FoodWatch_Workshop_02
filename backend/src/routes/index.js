const express = require('express');
const pool = require('../db/pool');
const filtersController = require('../controllers/filters.controller');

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

module.exports = router;
