const { pool, adminPool, initDb, withForeignKeyChecksDisabled } = require('../src/shared/database/database');

console.log('🔄 Resetting XenoBiz MySQL database...');

async function reset() {
  try {
    await withForeignKeyChecksDisabled(pool, async (connection) => {
      for (const table of ['payments', 'subscriptions', 'plans', 'shops']) {
        await connection.query(`DROP TABLE IF EXISTS \`${table}\``);
      }
    });
    await adminPool.query('DROP TABLE IF EXISTS admins');

    console.log('✅ MySQL tables dropped successfully!');

    // Re-create schema from schema.sql
    await initDb();
    console.log('✅ Fresh MySQL schema created!');
  } catch (err) {
    console.error('❌ MySQL database reset failed:', err);
    process.exit(1);
  }
}

reset();
