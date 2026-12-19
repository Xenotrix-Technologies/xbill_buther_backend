const featureRepository = require('../repositories/feature_repository');
const overrideRepository = require('../repositories/override_repository');
const entitlementService = require('../services/entitlement_service');

class FeatureController {
  async getFeatures(req, res, next) {
    try {
      let features = await featureRepository.findAll();
      if (features.length === 0) {
        await featureRepository.seedDefaultFeatures();
        features = await featureRepository.findAll();
      }
      res.json({ success: true, data: features });
    } catch (err) {
      next(err);
    }
  }

  async createFeature(req, res, next) {
    try {
      const feature = await featureRepository.create(req.body);
      res.status(201).json({ success: true, message: 'Feature registered successfully', data: feature });
    } catch (err) {
      next(err);
    }
  }

  async updateFeature(req, res, next) {
    try {
      const { id } = req.params;
      const feature = await featureRepository.update(id, req.body);
      res.json({ success: true, message: 'Feature updated successfully', data: feature });
    } catch (err) {
      next(err);
    }
  }

  async getMatrix(req, res, next) {
    try {
      let matrix = await featureRepository.getFullMatrix();
      if (matrix.features.length === 0) {
        await featureRepository.seedDefaultFeatures();
        matrix = await featureRepository.getFullMatrix();
      }
      res.json({ success: true, data: matrix });
    } catch (err) {
      next(err);
    }
  }

  async setPlanFeature(req, res, next) {
    try {
      const { planId } = req.params;
      const { featureId, accessLevel, limitValue, isEnabled } = req.body;
      const pf = await featureRepository.setPlanFeature(planId, featureId, { accessLevel, limitValue, isEnabled });
      res.json({ success: true, message: 'Plan feature entitlement updated', data: pf });
    } catch (err) {
      next(err);
    }
  }

  // Business Overrides
  async getOverrides(req, res, next) {
    try {
      const overrides = await overrideRepository.findAll();
      res.json({ success: true, data: overrides });
    } catch (err) {
      next(err);
    }
  }

  async createOverride(req, res, next) {
    try {
      const override = await overrideRepository.create(req.body);
      res.status(201).json({ success: true, message: 'Business feature override granted', data: override });
    } catch (err) {
      next(err);
    }
  }

  async deleteOverride(req, res, next) {
    try {
      const { id } = req.params;
      const deleted = await overrideRepository.delete(id);
      res.json({ success: true, message: 'Override revoked successfully', data: deleted });
    } catch (err) {
      next(err);
    }
  }

  async getShopEntitlements(req, res, next) {
    try {
      const { id } = req.params;
      const entitlements = await entitlementService.getEffectiveEntitlements(id);
      res.json({ success: true, data: entitlements });
    } catch (err) {
      next(err);
    }
  }
}

module.exports = new FeatureController();
