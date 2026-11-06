const express = require('express');
const cors = require('cors');
const env = require('./config/env');
const routes = require('./routes');

const app = express();
app.use(cors({ origin: env.corsOrigin }));
app.use(express.json());
app.use('/api', routes);

// Unknown route -> JSON 404 (instead of an HTML page)
app.use((req, res) => res.status(404).json({ error: 'Not found' }));

// Last-resort error handler (never leak internals)
// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  console.error(err.message);
  res.status(500).json({ error: 'Server error' });
});

module.exports = app;
