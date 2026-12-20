const featureRepository = require('../repositories/feature_repository');
const overrideRepository = require('../repositories/override_repository');
const shopRepository = require('../../shops/repositories/shop_repository');
const subscriptionRepository = require('../../subscriptions/repositories/subscription_repository');
const planRepository = require('../../plans/repositories/plan_repository');

class EntitlementService {
  async getEffectiveEntitlements(shopId) {
    const shop = await shopRepository.findById(shopId);
    if (!shop) {
      throw new Error('Business account not found');
    }

    // 1. Check business status
    const isSuspendedOrCancelled = shop.status === 'suspended' || shop.status === 'cancelled';
    
    // 2. Fetch Active Subscription & Plan
    const subscription = await subscriptionRepository.findActiveByShopId(shopId);
    let plan = null;
    if (subscription) {
      plan = await planRepository.findById(subscription.plan_id);
    }

    if (!plan) {
      // Fallback default Trial / Basic plan
      plan = {
        name: 'Trial',
        code: 'trial',
        limits: { users: 2, products: 100, invoices_per_month: 50 },
      };
    }

    // 3. Fetch Plan Features Allocation
    const planFeatures = plan.id ? await featureRepository.getPlanFeatures(plan.id) : [];
    
    // 4. Fetch Business Overrides
    const overrides = await overrideRepository.findByShopId(shopId);

    // 5. Fetch all system features
    const allFeatures = await featureRepository.findAll();

    const featureEntitlements = {};
    const limits = {
      users: plan.max_users || 5,
      products: plan.max_products || 500,
      invoices_per_month: plan.max_invoices || 200,
    };

    // Calculate plan feature baseline
    for (const feature of allFeatures) {
      const pf = planFeatures.find((pf) => pf.feature_id === feature.id || pf.feature_key === feature.key);
      let isEnabled = false;
      let accessLevel = 'Disabled';

      if (pf) {
        isEnabled = pf.is_enabled !== false && pf.access_level !== 'Disabled';
        accessLevel = pf.access_level || (isEnabled ? 'Enabled' : 'Disabled');
      } else {
        // Default Core features enabled for standard plans
        if (['sales', 'purchase', 'inventory', 'gst'].includes(feature.key)) {
          isEnabled = true;
          accessLevel = 'Enabled';
        }
      }

      featureEntitlements[feature.key] = {
        enabled: isEnabled && !isSuspendedOrCancelled,
        access_level: isSuspendedOrCancelled ? 'Disabled' : accessLevel,
        source: 'plan',
      };
    }

    // Apply Overrides
    for (const override of overrides) {
      const key = override.feature_key;
      const now = new Date();

      if (override.expires_at && new Date(override.expires_at) < now) {
        continue; // Expired override
      }

      if (override.override_type === 'enable' || override.access_level !== 'Disabled') {
        featureEntitlements[key] = {
          enabled: !isSuspendedOrCancelled,
          access_level: isSuspendedOrCancelled ? 'Disabled' : (override.access_level || 'Enabled'),
          source: 'override',
          reason: override.reason,
          expires_at: override.expires_at,
        };
      } else if (override.override_type === 'disable' || override.access_level === 'Disabled') {
        featureEntitlements[key] = {
          enabled: false,
          access_level: 'Disabled',
          source: 'override',
          reason: override.reason,
        };
      }

      if (override.limit_value !== null && override.limit_value !== undefined) {
        limits[key + '_limit'] = override.limit_value;
      }
    }

    return {
      shop_id: shopId,
      shop_name: shop.shop_name,
      status: shop.status,
      plan: {
        id: plan.id,
        name: plan.name,
        billing_cycle: plan.billing_cycle || 'monthly',
      },
      features: featureEntitlements,
      limits: limits,
    };
  }
}

module.exports = new EntitlementService();
