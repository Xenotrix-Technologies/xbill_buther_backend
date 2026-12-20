const express = require('express');
const router = express.Router();
const systemHealthService = require('../services/system_health_service');

router.get('/', async (req, res, next) => {
  try {
    const healthData = await systemHealthService.getSystemHealth();
    res.json({ success: true, data: healthData });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
