const { pool } = require('../../../shared/database/database');

class BusinessRepository {
  async userBelongsToBusiness(userId, businessId) {
    const result = await pool.query(
      `SELECT 1
       FROM business_users
       WHERE user_id = ? AND business_id = ? AND status = 'active'
       LIMIT 1`,
      [userId, businessId],
    );
    return result.rows.length > 0;
  }
}

module.exports = new BusinessRepository();
