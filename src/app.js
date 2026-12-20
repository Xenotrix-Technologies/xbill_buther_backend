const express = require('express');
const cors = require('cors');
const path = require('path');
const env = require('./config/env');
const modules = require('./modules');
const errorHandler = require('./shared/middleware/error_middleware');

const app = express();
const apiPrefix = '/api/v1';

app.use(cors({
  origin: env.CORS_ORIGINS.includes('*') ? '*' : env.CORS_ORIGINS,
}));
app.use(express.json());
app.use(express.static(path.join(__dirname, '../public')));

app.use((req, res, next) => {
  console.log(`[${new Date().toISOString()}] ${req.method} ${req.originalUrl}`);
  next();
});

app.get(`${apiPrefix}/health`, (req, res) => {
  res.json({
    status: 'online',
    service: 'XenoBiz Shop/Admin & Subscription Backend API',
    database: 'MySQL',
    timestamp: new Date().toISOString(),
  });
});

for (const module of modules) {
  for (const mountPath of module.paths) {
    app.use(`${apiPrefix}${mountPath}`, module.router);
  }
}

app.get('*', (req, res, next) => {
  if (req.originalUrl.startsWith('/api/')) return next();
  res.sendFile(path.join(__dirname, '../public/index.html'));
});

app.use(errorHandler);

module.exports = app;
