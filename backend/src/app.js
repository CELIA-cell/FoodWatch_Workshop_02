const express = require('express');
const cors = require('cors');
const env = require('./config/env');
const routes = require('./routes');

const app = express();
app.use(cors({ origin: env.corsOrigin }));
app.use(express.json());
app.use('/api', routes);

module.exports = app;
