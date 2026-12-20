const businessRepository = require('../../modules/shops/repositories/business_repository');

async function requireBusinessAccess(req, res, next) {
  // Extract businessId from header, query param, or user default
  const businessId = req.headers['x-business-id'] || req.query.businessId || (req.user && req.user.businessId);

  if (!businessId) {
    return res.status(400).json({
      success: false,
      message: 'Business profile required. Please complete business setup first.',
      code: 'BUSINESS_SETUP_REQUIRED',
    });
  }

  // Admin bypass
  if (req.user && req.user.role === 'ADMIN') {
    req.businessId = businessId;
    return next();
  }

  if (!req.user) {
    return res.status(401).json({
      success: false,
      message: 'Authentication required.',
    });
  }

  try {
    const belongs = await businessRepository.userBelongsToBusiness(req.user.userId, businessId);
    if (!belongs) {
      return res.status(403).json({
        success: false,
        message: 'Forbidden: You do not have access to this business data.',
      });
    }

    req.businessId = businessId;
    return next();
  } catch (error) {
    return next(error);
  }
}

module.exports = {
  requireBusinessAccess,
};
