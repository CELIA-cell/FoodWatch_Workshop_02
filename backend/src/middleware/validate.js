// Validation of query-string parameters shared by the analytics endpoints.
// Errors are always: 400 { "error": "<message>" }

function isRealDate(value) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const d = new Date(value + 'T00:00:00Z');
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

function validateQuery(req, res, next) {
  const bad = (message) => res.status(400).json({ error: message });
  const { category, from, to, metric, limit } = req.query;

  // Repeated parameters (?a=1&a=2) arrive as arrays: refuse them
  for (const [name, value] of Object.entries(req.query)) {
    if (typeof value !== 'string') return bad(`Parameter "${name}" must have a single value`);
  }

  for (const name of ['country_id', 'commodity_id']) {
    const value = req.query[name];
    if (value !== undefined && !/^\d{1,9}$/.test(value)) {
      return bad(`${name} must be a positive integer`);
    }
  }

  if (category !== undefined && (category.length === 0 || category.length > 50)) {
    return bad('category must be between 1 and 50 characters');
  }

  if (from !== undefined && !isRealDate(from)) return bad('from must be a valid date in YYYY-MM-DD format');
  if (to !== undefined && !isRealDate(to)) return bad('to must be a valid date in YYYY-MM-DD format');
  if (from !== undefined && to !== undefined && from > to) return bad('from must not be after to');

  if (metric !== undefined && !['increase', 'volatility'].includes(metric)) {
    return bad('metric must be "increase" or "volatility"');
  }

  if (limit !== undefined) {
    const n = Number(limit);
    if (!/^\d{1,2}$/.test(limit) || n < 1 || n > 20) return bad('limit must be an integer between 1 and 20');
  }

  next();
}

function requireCommodity(req, res, next) {
  if (req.query.commodity_id === undefined) {
    return res.status(400).json({ error: 'commodity_id is required' });
  }
  next();
}

module.exports = { validateQuery, requireCommodity };
