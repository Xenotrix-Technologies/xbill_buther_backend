const { pool } = require('../../../shared/database/database');
const { v4: uuidv4 } = require('uuid');

class AnnouncementRepository {
  async findAll() {
    const result = await pool.query('SELECT * FROM announcements ORDER BY priority DESC, created_at DESC');
    return result.rows;
  }

  async findActive() {
    const result = await pool.query(
      "SELECT * FROM announcements WHERE is_active = TRUE AND (expires_at IS NULL OR expires_at > CURRENT_TIMESTAMP) ORDER BY priority DESC, created_at DESC"
    );
    return result.rows;
  }

  async create(announcement) {
    const id = uuidv4();
    const result = await pool.query(
      `INSERT INTO announcements (id, title, message, type, target_type, target_value, priority, is_active, is_dismissible, start_date, expires_at)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
       RETURNING *`,
      [
        id,
        announcement.title,
        announcement.message,
        announcement.type || 'info',
        announcement.targetType || 'all',
        announcement.targetValue || null,
        announcement.priority || 'normal',
        announcement.isActive !== false,
        announcement.isDismissible !== false,
        announcement.startDate || new Date(),
        announcement.expiresAt || null,
      ]
    );
    return result.rows[0];
  }

  async update(id, announcement) {
    const result = await pool.query(
      `UPDATE announcements
       SET title = COALESCE($1, title),
           message = COALESCE($2, message),
           type = COALESCE($3, type),
           target_type = COALESCE($4, target_type),
           target_value = COALESCE($5, target_value),
           priority = COALESCE($6, priority),
           is_active = COALESCE($7, is_active),
           expires_at = COALESCE($8, expires_at),
           updated_at = CURRENT_TIMESTAMP
       WHERE id = $9
       RETURNING *`,
      [
        announcement.title,
        announcement.message,
        announcement.type,
        announcement.targetType,
        announcement.targetValue,
        announcement.priority,
        announcement.isActive,
        announcement.expiresAt,
        id,
      ]
    );
    return result.rows[0];
  }

  async delete(id) {
    const result = await pool.query('DELETE FROM announcements WHERE id = $1 RETURNING *', [id]);
    return result.rows[0];
  }
}

module.exports = new AnnouncementRepository();
