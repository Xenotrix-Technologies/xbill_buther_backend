const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { v4: uuidv4 } = require('uuid');
const env = require('../../../config/env');
const adminRepository = require('../../admin/repositories/admin_repository');
const shopRepository = require('../../shops/repositories/shop_repository');
const subscriptionRepository = require('../../subscriptions/repositories/subscription_repository');
const planRepository = require('../../plans/repositories/plan_repository');

class AuthService {
  async register({
    shopName,
    ownerName,
    email,
    phone,
    loginId,
    username,
    fullName,
    password,
    address,
    city,
    state,
    country,
    postalCode,
    gstNumber,
    businessType,
    role = 'OWNER',
  }) {
    const cleanLoginId = (loginId || username || (email && email.includes('@') ? email.split('@')[0] : phone) || `merchant_${uuidv4().substring(0, 6)}`).trim().toLowerCase();
    const cleanEmail = (email || (phone ? `${phone}@xenobiz.local` : `${cleanLoginId}@xenobiz.local`)).trim().toLowerCase();
    const cleanPassword = (password || '').trim();
    const cleanShopName = (shopName || 'New Shop').trim();
    const cleanOwnerName = (ownerName || fullName || username || 'Shop Owner').trim();

    if (!cleanEmail || !cleanPassword) {
      throw { statusCode: 400, message: 'Email/Username and password are required.' };
    }

    const existingEmail = await shopRepository.findByEmail(cleanEmail);
    if (existingEmail) {
      throw { statusCode: 409, message: 'Shop with this email already exists.' };
    }

    const existingLoginId = await shopRepository.findByLoginId(cleanLoginId);
    if (existingLoginId) {
      throw { statusCode: 409, message: 'Login ID / Username is already taken.' };
    }

    const salt = await bcrypt.genSalt(10);
    const passwordHash = await bcrypt.hash(cleanPassword, salt);

    const shopId = `shop_${uuidv4().substring(0, 8)}`;
    const newShop = await shopRepository.create({
      id: shopId,
      shopName: cleanShopName,
      ownerName: cleanOwnerName,
      email: cleanEmail,
      phone: phone || null,
      address: address || null,
      city: city || null,
      state: state || null,
      country: country || 'India',
      postalCode: postalCode || null,
      gstNumber: gstNumber || null,
      businessType: businessType || null,
      loginId: cleanLoginId,
      passwordHash,
      status: 'active',
      isVerified: true,
      role,
    });

    // Automatically assign default Free Plan subscription
    const allPlans = await planRepository.findAll();
    const freePlan = (await planRepository.findByName('Free')) || allPlans[0];
    if (freePlan) {
      const now = new Date();
      const endDate = new Date();
      endDate.setDate(endDate.getDate() + 14); // 14-day trial/free access

      await subscriptionRepository.create({
        id: `sub_${uuidv4().substring(0, 8)}`,
        shopId: newShop.id,
        planId: freePlan.id,
        planName: freePlan.name,
        status: 'trial',
        startDate: now.toISOString(),
        endDate: endDate.toISOString(),
        renewalDate: endDate.toISOString(),
        billingCycle: freePlan.billing_cycle || 'monthly',
        amount: freePlan.price || 0.0,
        currency: freePlan.currency || 'INR',
        autoRenew: true,
        provider: 'system',
      });
    }

    const token = jwt.sign(
      { shopId: newShop.id, userId: newShop.id, email: newShop.email, role: newShop.role },
      env.JWT_SECRET,
      { expiresIn: env.JWT_EXPIRES_IN }
    );

    const { password_hash, ...shopPayload } = newShop;

    return {
      token,
      shop: shopPayload,
      user: {
        id: newShop.id,
        username: newShop.login_id,
        fullName: newShop.owner_name,
        email: newShop.email,
        phone: newShop.phone,
        role: newShop.role,
        accountStatus: newShop.status,
      },
      business: {
        id: newShop.id,
        name: newShop.shop_name,
        ownerName: newShop.owner_name,
        email: newShop.email,
        phone: newShop.phone,
        city: newShop.city,
        state: newShop.state,
      },
    };
  }

  async login({ emailOrUsername, identifier, password }) {
    const cleanIdentifier = (identifier || emailOrUsername || '').trim();
    const cleanPassword = (password || '').trim();

    if (!cleanIdentifier || !cleanPassword) {
      throw { statusCode: 400, message: 'Email/Login ID and password are required.' };
    }

    // First check if this is a dedicated admin account login
    const admin = await adminRepository.findByEmailOrLoginId(cleanIdentifier);
    if (admin) {
      const isMatch = await bcrypt.compare(cleanPassword, admin.password_hash);
      if (!isMatch) {
        throw { statusCode: 401, message: 'Invalid credentials. Incorrect password.' };
      }

      if (admin.status !== 'active') {
        throw { statusCode: 403, message: `Admin account is ${admin.status}. Please contact system administrator.` };
      }

      await adminRepository.update(admin.id, { lastLoginAt: new Date().toISOString() });

      const token = jwt.sign(
        { adminId: admin.id, userId: admin.id, email: admin.email, role: admin.role || 'ADMIN', isAdmin: true },
        env.JWT_SECRET,
        { expiresIn: env.JWT_EXPIRES_IN }
      );

      const { password_hash, ...adminPayload } = admin;

      const userObj = {
        id: admin.id,
        username: admin.login_id || admin.email.split('@')[0],
        fullName: admin.name,
        email: admin.email,
        role: admin.role || 'ADMIN',
        accountStatus: admin.status,
      };

      return {
        token,
        admin: adminPayload,
        user: userObj,
        profile: userObj,
      };
    }

    const shop = await shopRepository.findByEmailOrLoginId(cleanIdentifier);
    if (!shop) {
      throw { statusCode: 404, message: 'Invalid credentials. Account not found.' };
    }

    const isMatch = await bcrypt.compare(cleanPassword, shop.password_hash);
    if (!isMatch) {
      throw { statusCode: 401, message: 'Invalid credentials. Incorrect password.' };
    }

    if (shop.status !== 'active') {
      throw { statusCode: 403, message: `Account is ${shop.status}. Please contact support.` };
    }

    await shopRepository.update(shop.id, { lastLoginAt: new Date().toISOString() });

    const subscription = await subscriptionRepository.findByShopId(shop.id);

    const token = jwt.sign(
      { shopId: shop.id, userId: shop.id, email: shop.email, role: shop.role },
      env.JWT_SECRET,
      { expiresIn: env.JWT_EXPIRES_IN }
    );

    const { password_hash, ...shopPayload } = shop;

    return {
      token,
      shop: shopPayload,
      subscription,
      user: {
        id: shop.id,
        username: shop.login_id,
        fullName: shop.owner_name,
        email: shop.email,
        phone: shop.phone,
        role: shop.role,
        accountStatus: shop.status,
      },
      business: {
        id: shop.id,
        name: shop.shop_name,
        ownerName: shop.owner_name,
        email: shop.email,
        phone: shop.phone,
        city: shop.city,
        state: shop.state,
      },
    };
  }

  async getCurrentShop(targetId) {
    const admin = await adminRepository.findById(targetId);
    if (admin) {
      const { password_hash, ...adminPayload } = admin;
      return {
        admin: adminPayload,
        user: {
          id: admin.id,
          username: admin.login_id,
          fullName: admin.name,
          email: admin.email,
          role: admin.role,
          accountStatus: admin.status,
        },
      };
    }

    const shop = await shopRepository.findById(targetId);
    if (!shop) {
      throw { statusCode: 404, message: 'Account profile not found.' };
    }

    const subscription = await subscriptionRepository.findByShopId(shop.id);
    const { password_hash, ...shopPayload } = shop;

    return {
      shop: shopPayload,
      subscription,
      user: {
        id: shop.id,
        username: shop.login_id,
        fullName: shop.owner_name,
        email: shop.email,
        phone: shop.phone,
        role: shop.role,
        accountStatus: shop.status,
      },
      business: {
        id: shop.id,
        name: shop.shop_name,
        ownerName: shop.owner_name,
        email: shop.email,
        phone: shop.phone,
        city: shop.city,
        state: shop.state,
      },
    };
  }
}

module.exports = new AuthService();
