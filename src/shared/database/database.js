const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');
const env = require('../../config/env');

function createRawPool(database) {
  if (!database.user || !database.database) {
    throw new Error('MYSQL_USER and MYSQL_DATABASE must be configured');
  }

  return mysql.createPool({
    host: database.host,
    port: database.port,
    user: database.user,
    password: database.password,
    database: database.database,
    waitForConnections: true,
    connectionLimit: database.connectionLimit,
    queueLimit: database.queueLimit,
    ssl: database.ssl ? { rejectUnauthorized: true } : undefined,
  });
}

function normalizeQuery(text, values = []) {
  const placeholders = [];
  let sql = text.replace(/\$(\d+)/g, (_, position) => {
    placeholders.push(values[Number(position) - 1]);
    return '?';
  });

  sql = sql
    .replace(/::(?:INTEGER|FLOAT|JSONB)\b/gi, '')
    .replace(/\bEXCLUDED\.([a-z_][a-z0-9_]*)/gi, (_, column) => `VALUES(\`${column}\`)`);
  sql = sql.split(/('(?:''|\\.|[^'])*'|"(?:\\.|[^"])*"|`[^`]*`)/g)
    .map((part, index) => index % 2 ? part : part.replace(
      /(?<![\w`])(?:key|value)(?![\w`])/gi,
      (identifier, offset, source) => {
        if (identifier.toLowerCase() === 'key' && /(?:primary|foreign|unique)\s+$/i.test(source.slice(0, offset))) {
          return identifier;
        }
        return `\`${identifier}\``;
      },
    ))
    .join('');

  if (/ON CONFLICT\s*\(([^)]+)\)\s*DO\s+UPDATE\s+SET/i.test(sql)) {
    sql = sql.replace(/ON CONFLICT\s*\([^)]+\)\s*DO\s+UPDATE\s+SET/i, 'ON DUPLICATE KEY UPDATE');
  } else if (/ON CONFLICT\s*\([^)]+\)\s*DO NOTHING/i.test(sql)) {
    sql = sql.replace(/ON CONFLICT\s*\([^)]+\)\s*DO NOTHING/i, '');
    sql = sql.replace(/^\s*INSERT\s+INTO/i, 'INSERT IGNORE INTO');
  }

  if (placeholders.length === 0) {
    return { sql, values };
  }
  return { sql, values: placeholders };
}

function getWhereClause(sql) {
  const match = sql.match(/\bWHERE\b([\s\S]*?)(?:\s+RETURNING\s+\*|\s*;?\s*$)/i);
  return match ? match[1].trim().replace(/;$/, '') : null;
}

function paramsForClause(sql, values, clause) {
  const indexes = [...clause.matchAll(/\$(\d+)/g)].map((match) => Number(match[1]) - 1);
  return indexes.map((index) => values[index]);
}

async function queryWithRows(rawPool, text, values = []) {
  const returning = text.match(/\s+RETURNING\s+\*\s*;?\s*$/i);
  const statement = returning ? text.slice(0, returning.index).trim() : text.trim();
  const { sql, values: params } = normalizeQuery(statement, values);

  if (!returning) {
    const [result] = await rawPool.query(sql, params);
    return {
      rows: Array.isArray(result) ? result : [],
      rowCount: Array.isArray(result) ? result.length : result.affectedRows,
    };
  }

  const operation = statement.match(/^\s*(INSERT|UPDATE|DELETE)\s+/i)?.[1]?.toUpperCase();
  const table = statement.match(/^\s*(?:INSERT(?:\s+IGNORE)?\s+INTO|UPDATE|DELETE\s+FROM)\s+`?([a-z_][a-z0-9_]*)`?/i)?.[1];
  if (!operation || !table) {
    throw new Error('Unsupported MySQL RETURNING query');
  }

  let lookup;
  if (operation === 'INSERT') {
    const insert = statement.match(/INSERT(?:\s+IGNORE)?\s+INTO\s+`?[a-z_][a-z0-9_]*`?\s*\(([^)]+)\)\s*VALUES\s*\(([^)]+)\)/i);
    if (!insert) {
      throw new Error('Unable to determine inserted row for MySQL RETURNING query');
    }

    const columns = insert[1].split(',').map((column) => column.trim().replace(/[`"]/g, '').toLowerCase());
    const valueTokens = insert[2].split(',').map((value) => value.trim());
    const conflictColumns = statement.match(/ON CONFLICT\s*\(([^)]+)\)/i)?.[1]
      ?.split(',')
      .map((column) => column.trim().replace(/[`"]/g, '').toLowerCase());
    const lookupColumns = conflictColumns?.length ? conflictColumns : ['id'];
    const lookupValues = lookupColumns.map((column) => {
      const index = columns.indexOf(column);
      const placeholder = valueTokens[index]?.match(/^\$(\d+)$/);
      return placeholder ? values[Number(placeholder[1]) - 1] : undefined;
    });
    if (lookupValues.every((value) => value !== undefined)) {
      lookup = { columns: lookupColumns, values: lookupValues };
    }
  } else {
    const where = getWhereClause(text);
    if (!where) {
      throw new Error('Unable to determine affected row for MySQL RETURNING query');
    }
    lookup = { where, values: paramsForClause(text, values, where) };
  }

  const connection = await rawPool.getConnection();
  try {
    await connection.beginTransaction();
    const rows = operation === 'DELETE'
      ? await selectReturnedRows(connection, table, lookup, true)
      : null;

    await connection.query(sql, params);
    const returnedRows = operation === 'DELETE'
      ? rows
      : lookup ? await selectReturnedRows(connection, table, lookup, true) : [];
    await connection.commit();
    return { rows: returnedRows, rowCount: returnedRows.length };
  } catch (error) {
    await connection.rollback();
    throw error;
  } finally {
    connection.release();
  }
}

async function selectReturnedRows(connection, table, lookup, lockForUpdate = false) {
  if (!lookup) {
    return [];
  }
  const where = lookup.where
    ? `(${lookup.where.replace(/\$(\d+)/g, '?')})`
    : lookup.columns.map((column) => `\`${column}\` = ?`).join(' AND ');
  const lock = lockForUpdate ? ' FOR UPDATE' : '';
  const [rows] = await connection.query(`SELECT * FROM \`${table}\` WHERE ${where} LIMIT 1${lock}`, lookup.values);
  return rows;
}

function createPool(database) {
  const rawPool = createRawPool(database);
  return {
    query: (text, values) => queryWithRows(rawPool, text, values),
    getConnection: () => rawPool.getConnection(),
    end: () => rawPool.end(),
    on: (...args) => rawPool.on(...args),
    rawPool,
  };
}

const pool = createPool(env.database);
const adminDatabase = env.adminDatabase || env.database;
const adminPool = adminDatabase === env.database ? pool : createPool(adminDatabase);

pool.on('connection', () => {
  console.log('MySQL shop database connected');
});
pool.on('error', (error) => {
  console.error('Unexpected MySQL shop database error:', error);
});

if (adminPool !== pool) {
  adminPool.on('connection', () => {
    console.log('MySQL dedicated admin database connected');
  });
  adminPool.on('error', (error) => {
    console.error('Unexpected MySQL admin database error:', error);
  });
}

async function adminQuery(text, params) {
  return adminPool.query(text, params);
}

async function withForeignKeyChecksDisabled(targetPool, operation) {
  const connection = await targetPool.getConnection();
  try {
    await connection.query('SET FOREIGN_KEY_CHECKS = 0');
    return await operation(connection);
  } finally {
    try {
      await connection.query('SET FOREIGN_KEY_CHECKS = 1');
    } finally {
      connection.release();
    }
  }
}

async function truncateTables(targetPool, tables) {
  for (const table of tables) {
    if (!/^[a-z_][a-z0-9_]*$/i.test(table)) {
      throw new Error(`Invalid table name for truncate: ${table}`);
    }
  }
  return withForeignKeyChecksDisabled(targetPool, async (connection) => {
    for (const table of tables) {
      await connection.query(`TRUNCATE TABLE \`${table}\``);
    }
  });
}

async function runSchema(rawPool, schemaSql) {
  const statements = schemaSql.split(';')
    .map((part) => part.replace(/^\s*(?:--[^\r\n]*\r?\n\s*)+/, '').trim())
    .filter(Boolean);

  for (const statement of statements) {
    const index = statement.match(/^CREATE\s+INDEX\s+(?:IF\s+NOT\s+EXISTS\s+)?([a-z_][a-z0-9_]*)\s+ON\s+([a-z_][a-z0-9_]*)/i);
    if (index) {
      const [existing] = await rawPool.query(
        'SELECT 1 FROM information_schema.statistics WHERE table_schema = DATABASE() AND table_name = ? AND index_name = ? LIMIT 1',
        [index[2], index[1]],
      );
      if (existing.length) {
        continue;
      }
      await rawPool.query(normalizeQuery(statement.replace(/IF\s+NOT\s+EXISTS\s+/i, '')).sql);
      continue;
    }
    await rawPool.query(normalizeQuery(statement).sql);
  }
}

async function initDb() {
  try {
    const schemaPath = path.join(__dirname, 'schema.sql');
    const schemaSql = fs.readFileSync(schemaPath, 'utf8');
    await runSchema(pool.rawPool, schemaSql);

    const migrationPath = path.join(__dirname, 'migrations_v2_multi_business.sql');
    if (fs.existsSync(migrationPath)) {
      const migrationSql = fs.readFileSync(migrationPath, 'utf8');
      await runSchema(pool.rawPool, migrationSql);
    }

    if (adminPool !== pool) {
      await runSchema(adminPool.rawPool, schemaSql);
      if (fs.existsSync(migrationPath)) {
        const migrationSql = fs.readFileSync(migrationPath, 'utf8');
        await runSchema(adminPool.rawPool, migrationSql);
      }
    }

    console.log('MySQL database & multi-business schemas initialized successfully');
  } catch (error) {
    console.error('MySQL database initialization failed:', error);
    throw error;
  }
}

module.exports = {
  pool,
  adminPool,
  adminQuery,
  initDb,
  truncateTables,
  withForeignKeyChecksDisabled,
  normalizeQuery,
  queryWithRows,
};
