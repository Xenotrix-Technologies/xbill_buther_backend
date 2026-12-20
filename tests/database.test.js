process.env.MYSQL_USER ||= 'test';
process.env.MYSQL_DATABASE ||= 'test';

const assert = require('node:assert/strict');
const test = require('node:test');
const { normalizeQuery, queryWithRows, truncateTables } = require('../src/shared/database/database');

function createMockPool(query) {
  const connection = {
    beginTransaction: async () => {},
    query,
    commit: async () => {},
    rollback: async () => {},
    release: () => {},
  };
  return {
    async getConnection() {
      return connection;
    },
  };
}

test('normalizes numbered parameters and upserts for MySQL', () => {
  const result = normalizeQuery(
    'INSERT INTO features (`key`, name) VALUES ($1, $2) ON CONFLICT (key) DO UPDATE SET name = EXCLUDED.name, updated_at = $2',
    ['inventory', 'Inventory'],
  );

  assert.match(result.sql, /ON DUPLICATE KEY UPDATE/);
  assert.match(result.sql, /name = VALUES\(`name`\)/);
  assert.deepEqual(result.values, ['inventory', 'Inventory', 'Inventory']);

  const identifier = normalizeQuery("SELECT 'key' AS label, key, value FROM feature_flags");
  assert.equal(identifier.sql, "SELECT 'key' AS label, `key`, `value` FROM feature_flags");

  const constraints = normalizeQuery(
    'CREATE TABLE example (id VARCHAR(36) PRIMARY KEY, parent_id VARCHAR(36), FOREIGN KEY (parent_id) REFERENCES example(id))',
  );
  assert.equal(
    constraints.sql,
    'CREATE TABLE example (id VARCHAR(36) PRIMARY KEY, parent_id VARCHAR(36), FOREIGN KEY (parent_id) REFERENCES example(id))',
  );
});

test('returns the inserted row for a MySQL insert with RETURNING', async () => {
  const calls = [];
  const rawPool = createMockPool(async (sql, values) => {
    calls.push({ sql, values });
    if (sql.startsWith('SELECT')) {
      return [[{ id: 'plan-1', name: 'Free' }], []];
    }
    return [{ affectedRows: 1 }, []];
  });

  const result = await queryWithRows(
    rawPool,
    'INSERT INTO plans (id, name) VALUES ($1, $2) RETURNING *',
    ['plan-1', 'Free'],
  );

  assert.deepEqual(result.rows, [{ id: 'plan-1', name: 'Free' }]);
  assert.deepEqual(calls[0], {
    sql: 'INSERT INTO plans (id, name) VALUES (?, ?)',
    values: ['plan-1', 'Free'],
  });
  assert.equal(calls[1].sql, 'SELECT * FROM `plans` WHERE `id` = ? LIMIT 1 FOR UPDATE');
  assert.deepEqual(calls[1].values, ['plan-1']);
});

test('returns the matched row before deleting a MySQL row with RETURNING', async () => {
  const calls = [];
  const rawPool = createMockPool(async (sql, values) => {
    calls.push(sql);
    if (sql.startsWith('SELECT')) {
      return [[{ id: 'admin-1' }], []];
    }
    return [{ affectedRows: 1 }, []];
  });

  const result = await queryWithRows(
    rawPool,
    'DELETE FROM admins WHERE id = $1 RETURNING *',
    ['admin-1'],
  );

  assert.deepEqual(result.rows, [{ id: 'admin-1' }]);
  assert.deepEqual(calls, [
    'SELECT * FROM `admins` WHERE (id = ?) LIMIT 1 FOR UPDATE',
    'DELETE FROM admins WHERE id = ?',
  ]);
});

test('returns the updated row for a MySQL update with RETURNING', async () => {
  const calls = [];
  const rawPool = createMockPool(async (sql, values) => {
    calls.push({ sql, values });
    if (sql.startsWith('SELECT')) {
      return [[{ id: 'feature-1', name: 'Updated' }], []];
    }
    return [{ affectedRows: 1 }, []];
  });

  const result = await queryWithRows(
    rawPool,
    'UPDATE features SET name = $1 WHERE id = $2 RETURNING *',
    ['Updated', 'feature-1'],
  );

  assert.deepEqual(result.rows, [{ id: 'feature-1', name: 'Updated' }]);
  assert.deepEqual(calls[0], {
    sql: 'UPDATE features SET name = ? WHERE id = ?',
    values: ['Updated', 'feature-1'],
  });
  assert.deepEqual(calls[1], {
    sql: 'SELECT * FROM `features` WHERE (id = ?) LIMIT 1 FOR UPDATE',
    values: ['feature-1'],
  });
});

test('disables foreign-key checks on one connection while truncating', async () => {
  const statements = [];
  let released = false;
  const targetPool = {
    async getConnection() {
      return {
        async query(sql) {
          statements.push(sql);
        },
        release() {
          released = true;
        },
      };
    },
  };

  await truncateTables(targetPool, ['shops', 'plans']);

  assert.deepEqual(statements, [
    'SET FOREIGN_KEY_CHECKS = 0',
    'TRUNCATE TABLE `shops`',
    'TRUNCATE TABLE `plans`',
    'SET FOREIGN_KEY_CHECKS = 1',
  ]);
  assert.equal(released, true);
});
