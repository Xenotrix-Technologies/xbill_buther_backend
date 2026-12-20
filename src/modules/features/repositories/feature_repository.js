const { pool } = require('../../../shared/database/database');
const { v4: uuidv4 } = require('uuid');

class FeatureRepository {
  async findAll() {
    const result = await pool.query(`
      SELECT * FROM features ORDER BY category, name ASC
    `);
    return result.rows;
  }

  async findById(id) {
    const result = await pool.query('SELECT * FROM features WHERE id = $1', [id]);
    return result.rows[0] || null;
  }

  async findByKey(key) {
    const result = await pool.query('SELECT * FROM features WHERE key = $1', [key]);
    return result.rows[0] || null;
  }

  async create(feature) {
    const id = feature.id || uuidv4();
    const result = await pool.query(
      `INSERT INTO features (id, key, name, description, category, icon, status, rollout_status)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
       RETURNING *`,
      [
        id,
        feature.key,
        feature.name,
        feature.description || '',
        feature.category || 'General',
        feature.icon || 'star',
        feature.status || 'active',
        feature.rollout_status || 'ga',
      ]
    );
    return result.rows[0];
  }

  async update(id, feature) {
    const result = await pool.query(
      `UPDATE features 
       SET name = COALESCE($1, name),
           description = COALESCE($2, description),
           category = COALESCE($3, category),
           icon = COALESCE($4, icon),
           status = COALESCE($5, status),
           rollout_status = COALESCE($6, rollout_status),
           updated_at = CURRENT_TIMESTAMP
       WHERE id = $7
       RETURNING *`,
      [feature.name, feature.description, feature.category, feature.icon, feature.status, feature.rollout_status, id]
    );
    return result.rows[0];
  }

  async getPlanFeatures(planId) {
    const result = await pool.query(
      `SELECT pf.*, f.key as feature_key, f.name as feature_name, f.category, f.description, f.icon
       FROM plan_features pf
       JOIN features f ON pf.feature_id = f.id
       WHERE pf.plan_id = $1`,
      [planId]
    );
    return result.rows;
  }

  async setPlanFeature(planId, featureId, { accessLevel, limitValue, isEnabled }) {
    const id = uuidv4();
    const result = await pool.query(
      `INSERT INTO plan_features (id, plan_id, feature_id, access_level, limit_value, is_enabled)
       VALUES ($1, $2, $3, $4, $5, $6)
       ON CONFLICT (plan_id, feature_id) 
       DO UPDATE SET access_level = $4, limit_value = $5, is_enabled = $6, updated_at = CURRENT_TIMESTAMP
       RETURNING *`,
      [id, planId, featureId, accessLevel || 'Enabled', limitValue !== undefined ? limitValue : null, isEnabled !== false]
    );
    return result.rows[0];
  }

  async getFullMatrix() {
    const features = await this.findAll();
    const plansResult = await pool.query('SELECT id, name FROM plans ORDER BY price ASC');
    const plans = plansResult.rows;

    const pfResult = await pool.query('SELECT * FROM plan_features');
    const planFeatures = pfResult.rows;

    return {
      features,
      plans,
      planFeatures,
    };
  }

  async seedDefaultFeatures() {
    const defaultFeatures = [
      { key: 'sales', name: 'Sales Invoicing & POS', category: 'Sales', description: 'Create and manage invoices and POS sales' },
      { key: 'purchase', name: 'Purchase Management', category: 'Purchases', description: 'Purchase orders and vendor bills' },
      { key: 'inventory', name: 'Inventory & Stock Control', category: 'Inventory', description: 'Track items, stock levels, and warehouses' },
      { key: 'gst', name: 'GST & Tax Reports', category: 'GST', description: 'GSTR-1, GSTR-3B tax calculations and filings' },
      { key: 'recurring_invoice', name: 'Recurring Invoices', category: 'Sales', description: 'Automated recurring billing schedules' },
      { key: 'advanced_reports', name: 'Advanced Business Analytics', category: 'Reports', description: 'Custom financial and profitability reports' },
      { key: 'whatsapp', name: 'WhatsApp Notifications', category: 'Communication', description: 'Send invoices and reminders via WhatsApp' },
      { key: 'multi_warehouse', name: 'Multi-Warehouse Tracking', category: 'Inventory', description: 'Manage stock across multiple locations' },
      { key: 'barcode', name: 'Barcode Printing & Scanning', category: 'Inventory', description: 'Generate and scan product barcodes' },
      { key: 'stock_adjustment', name: 'Stock Adjustments', category: 'Inventory', description: 'Adjust physical stock discrepancies' },
      { key: 'credit_note', name: 'Credit Notes / Sales Return', category: 'Sales', description: 'Issue credit notes to customers' },
      { key: 'debit_note', name: 'Debit Notes / Purchase Return', category: 'Purchases', description: 'Issue debit notes to suppliers' },
      { key: 'quotation', name: 'Quotations & Estimates', category: 'Sales', description: 'Create and convert quotes to invoices' },
    ];

    for (const f of defaultFeatures) {
      await pool.query(
        `INSERT INTO features (id, key, name, description, category)
         VALUES ($1, $2, $3, $4, $5)
         ON CONFLICT (key) DO NOTHING`,
        [uuidv4(), f.key, f.name, f.description, f.category]
      );
    }
  }
}

module.exports = new FeatureRepository();
