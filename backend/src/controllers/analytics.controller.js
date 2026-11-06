const service = require('../services/analytics.service');

// Wraps a service function: returns its result as JSON, or a generic 500
function handler(fn) {
  return async (req, res) => {
    try {
      res.json(await fn(req.query));
    } catch (e) {
      console.error(e.message);
      res.status(500).json({ error: 'Database error' });
    }
  };
}

module.exports = {
  getKpis: handler(service.getKpis),
  getTrends: handler(service.getTrends),
  getCountryComparison: handler(service.getCountryComparison),
  getCommodityRanking: handler(service.getCommodityRanking),
  getGlobalIndices: handler(service.getGlobalIndices),
};
