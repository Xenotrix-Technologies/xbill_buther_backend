const express = require('express');
const router = express.Router();
const featureController = require('../controllers/feature_controller');

router.get('/', featureController.getFeatures);
router.post('/', featureController.createFeature);
router.put('/:id', featureController.updateFeature);

router.get('/matrix', featureController.getMatrix);
router.put('/plans/:planId', featureController.setPlanFeature);

router.get('/overrides', featureController.getOverrides);
router.post('/overrides', featureController.createOverride);
router.delete('/overrides/:id', featureController.deleteOverride);

router.get('/entitlements/:id', featureController.getShopEntitlements);

module.exports = router;
