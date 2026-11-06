const { Pool, types } = require('pg');
const env = require('../config/env');

// Return real JSON numbers and plain date strings instead of pg's defaults:
// NUMERIC (1700) -> number, BIGINT (20) -> number, DATE (1082) -> 'YYYY-MM-DD'
types.setTypeParser(1700, (v) => parseFloat(v));
types.setTypeParser(20, (v) => parseInt(v, 10));
types.setTypeParser(1082, (v) => v);

module.exports = new Pool(env.db);
