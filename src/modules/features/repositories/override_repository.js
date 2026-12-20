const { pool } = require('../../../shared/database/database');
const { v4: uuidv4 } = require('uuid');

class OverrideRepository {
  async findAll() {
    const result = await pool.query(`
      SELECT bo.*, s.shop_name, f.key as feature_key, f.name as feature_name
      FROM business_overrides bo
      JOIN shops s ON bo.shop_id = s.id
      JOIN features f ON bo.feature_id = f.id
      ORDER BY bo.created_at DESC
    `);
    return result.rows;
  }

  async findByShopId(shopId) {
    const result = await pool.query(
      `SELECT bo.*, f.key as feature_key, f.name as feature_name, f.category
       FROM business_overrides bo
       JOIN features f ON bo.feature_id = f.id
       WHERE bo.shop_id = $1 AND bo.status = 'active'`,
      [shopId]
    );
    return result.rows;
  }

  async create(overrideData) {
    const id = uuidv4();
    const result = await pool.query(
      `INSERT INTO business_overrides 
       (id, shop_id, feature_id, override_type, access_level, limit_value, reason, granted_by, expires_at, status)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, 'active')
       ON CONFLICT (shop_id, feature_id)
       DO UPDATE SET override_type = $4, access_level = $5, limit_value = $6, reason = $7, granted_by = $8, expires_at = $9, status = 'active', updated_at = CURRENT_TIMESTAMP
       RETURNING *`,
      [
        id,
        overrideData.shopId,
        overrideData.featureId,
        overrideData.overrideType || 'enable',
        overrideData.accessLevel || 'Enabled',
        overrideData.limitValue !== undefined ? overrideData.limitValue : null,
        overrideData.reason || 'Admin Override',
        overrideData.grantedBy || 'Admin',
        overrideData.expiresAt || null,
      ]
    );
    return result.rows[0];
  }

  async delete(id) {
    const result = await pool.query('DELETE FROM business_overrides WHERE id = $1 RETURNING *', [id]);
    return result.rows[0];
  }

  async revokeByShopAndFeature(shopId, featureId) {
    const result = await pool.query(
      "UPDATE business_overrides SET status = 'revoked', updated_at = CURRENT_TIMESTAMP WHERE shop_id = $1 AND feature_id = $2 RETURNING *",
      [shopId, featureId]
    );
    return result.rows[0];
  }
}

module.exports = new OverrideRepository();
