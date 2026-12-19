require('dotenv').config();
const { pool } = require('../src/db/database');

async function inspectDatabase() {
  console.log('=== 1. TABLES ===');
  const tables = await pool.query(`
    SELECT table_name 
    FROM information_schema.tables 
    WHERE table_schema = 'public' 
    ORDER BY table_name;
  `);
  console.log(JSON.stringify(tables.rows, null, 2));

  console.log('=== 2. COLUMNS & DATA TYPES ===');
  const columns = await pool.query(`
    SELECT table_name, column_name, data_type, character_maximum_length, is_nullable, column_default
    FROM information_schema.columns
    WHERE table_schema = 'public'
    ORDER BY table_name, ordinal_position;
  `);
  console.log(JSON.stringify(columns.rows, null, 2));

  console.log('=== 3. PRIMARY KEYS ===');
  const primaryKeys = await pool.query(`
    SELECT kcu.table_name, kcu.column_name, tc.constraint_name
    FROM information_schema.table_constraints tc
    JOIN information_schema.key_column_usage kcu
      ON tc.constraint_name = kcu.constraint_name
     AND tc.table_schema = kcu.table_schema
    WHERE tc.constraint_type = 'PRIMARY KEY'
      AND tc.table_schema = 'public'
    ORDER BY kcu.table_name, kcu.column_name;
  `);
  console.log(JSON.stringify(primaryKeys.rows, null, 2));

  console.log('=== 4. FOREIGN KEYS ===');
  const foreignKeys = await pool.query(`
    SELECT
      tc.table_name,
      kcu.column_name,
      ccu.table_name AS foreign_table_name,
      ccu.column_name AS foreign_column_name,
      tc.constraint_name
    FROM information_schema.table_constraints AS tc
    JOIN information_schema.key_column_usage AS kcu
      ON tc.constraint_name = kcu.constraint_name
      AND tc.table_schema = kcu.table_schema
    JOIN information_schema.constraint_column_usage AS ccu
      ON ccu.constraint_name = tc.constraint_name
      AND ccu.table_schema = tc.table_schema
    WHERE tc.constraint_type = 'FOREIGN KEY'
      AND tc.table_schema = 'public';
  `);
  console.log(JSON.stringify(foreignKeys.rows, null, 2));

  console.log('=== 5. UNIQUE & CHECK CONSTRAINTS ===');
  const constraints = await pool.query(`
    SELECT tc.table_name, tc.constraint_name, tc.constraint_type, cc.check_clause
    FROM information_schema.table_constraints tc
    LEFT JOIN information_schema.check_constraints cc
      ON tc.constraint_name = cc.constraint_name
    WHERE tc.table_schema = 'public'
      AND tc.constraint_type IN ('UNIQUE', 'CHECK')
    ORDER BY tc.table_name, tc.constraint_name;
  `);
  console.log(JSON.stringify(constraints.rows, null, 2));

  console.log('=== 6. INDEXES ===');
  const indexes = await pool.query(`
    SELECT tablename, indexname, indexdef
    FROM pg_indexes
    WHERE schemaname = 'public'
    ORDER BY tablename, indexname;
  `);
  console.log(JSON.stringify(indexes.rows, null, 2));

  console.log('=== 7. ENUM TYPES ===');
  const enums = await pool.query(`
    SELECT t.typname AS enum_name, e.enumlabel AS enum_value
    FROM pg_type t
    JOIN pg_enum e ON t.oid = e.enumtypid
    JOIN pg_catalog.pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public'
    ORDER BY enum_name, e.enumsortorder;
  `);
  console.log(JSON.stringify(enums.rows, null, 2));

  console.log('=== 8. TRIGGERS & FUNCTIONS ===');
  const triggers = await pool.query(`
    SELECT trigger_name, event_object_table, action_statement, action_timing, event_manipulation
    FROM information_schema.triggers
    WHERE trigger_schema = 'public';
  `);
  console.log(JSON.stringify(triggers.rows, null, 2));

  console.log('=== 9. ROW COUNTS / EXISTING SEED DATA SUMMARY ===');
  for (const row of tables.rows) {
    const countRes = await pool.query(`SELECT COUNT(*) FROM "${row.table_name}"`);
    console.log(`${row.table_name}: ${countRes.rows[0].count} rows`);
  }

  await pool.end();
}

inspectDatabase().catch(err => {
  console.error(err);
  process.exit(1);
});
