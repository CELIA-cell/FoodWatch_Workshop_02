const { Pool } = require('pg');
const env = require('../config/env');

module.exports = new Pool(env.db);
