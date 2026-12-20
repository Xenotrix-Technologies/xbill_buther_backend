require('dotenv').config();

function parseBoolean(name) {
  const value = process.env[name];
  if (value === 'true') return true;
  if (value === 'false') return false;
  throw new Error(`${name} must be set to "true" or "false"`);
}

function parseOrigins(value) {
  return value.split(',').map((origin) => origin.trim()).filter(Boolean);
}

const database = {
  host: process.env.MYSQL_HOST,
  port: Number(process.env.MYSQL_PORT),
  user: process.env.MYSQL_USER,
  password: process.env.MYSQL_PASSWORD,
  database: process.env.MYSQL_DATABASE,
  connectionLimit: Number(process.env.MYSQL_CONNECTION_LIMIT),
  queueLimit: Number(process.env.MYSQL_QUEUE_LIMIT),
  ssl: process.env.MYSQL_SSL === 'true',
};

const adminDatabase = process.env.MYSQL_ADMIN_DATABASE
  ? {
      host: process.env.MYSQL_ADMIN_HOST || database.host,
      port: Number(process.env.MYSQL_ADMIN_PORT || process.env.MYSQL_PORT),
      user: process.env.MYSQL_ADMIN_USER || database.user,
      password: process.env.MYSQL_ADMIN_PASSWORD ?? database.password,
      database: process.env.MYSQL_ADMIN_DATABASE,
      connectionLimit: Number(process.env.MYSQL_ADMIN_CONNECTION_LIMIT || process.env.MYSQL_CONNECTION_LIMIT),
      queueLimit: Number(process.env.MYSQL_ADMIN_QUEUE_LIMIT || process.env.MYSQL_QUEUE_LIMIT),
      ssl: process.env.MYSQL_ADMIN_SSL === undefined
        ? database.ssl
        : parseBoolean('MYSQL_ADMIN_SSL'),
    }
  : null;

const env = {
  PORT: Number(process.env.PORT),
  APP_HOST: process.env.APP_HOST,
  NODE_ENV: process.env.NODE_ENV,
  CORS_ORIGINS: process.env.CORS_ORIGINS ? parseOrigins(process.env.CORS_ORIGINS) : [],
  API_BASE_URL: process.env.API_BASE_URL,
  database,
  adminDatabase,
  JWT_SECRET: process.env.JWT_SECRET,
  JWT_EXPIRES_IN: process.env.JWT_EXPIRES_IN,
  ADMIN_INITIAL_EMAIL: process.env.ADMIN_INITIAL_EMAIL,
  ADMIN_INITIAL_LOGIN_ID: process.env.ADMIN_INITIAL_LOGIN_ID,
  ADMIN_INITIAL_PASSWORD: process.env.ADMIN_INITIAL_PASSWORD,
  DEMO_SHOP_EMAIL: process.env.DEMO_SHOP_EMAIL,
  SEED_DEMO_PASSWORD: process.env.SEED_DEMO_PASSWORD,
  SEED_SUPPORT_PASSWORD: process.env.SEED_SUPPORT_PASSWORD,
  SEED_READONLY_PASSWORD: process.env.SEED_READONLY_PASSWORD,
};

function validateEnv() {
  const required = [
    'PORT',
    'APP_HOST',
    'NODE_ENV',
    'CORS_ORIGINS',
    'MYSQL_HOST',
    'MYSQL_PORT',
    'MYSQL_USER',
    'MYSQL_PASSWORD',
    'MYSQL_DATABASE',
    'MYSQL_CONNECTION_LIMIT',
    'MYSQL_QUEUE_LIMIT',
    'MYSQL_SSL',
    'JWT_SECRET',
    'JWT_EXPIRES_IN',
    'API_BASE_URL',
    'ADMIN_INITIAL_EMAIL',
    'ADMIN_INITIAL_LOGIN_ID',
    'ADMIN_INITIAL_PASSWORD',
  ];
  const missing = required.filter((name) => process.env[name] === undefined || process.env[name] === '');
  if (missing.length) {
    throw new Error(`Missing required environment variables: ${missing.join(', ')}`);
  }
  if (!Number.isInteger(env.PORT) || env.PORT < 1 || env.PORT > 65535) {
    throw new Error('PORT must be an integer between 1 and 65535');
  }
  if (!Number.isInteger(database.port) || database.port < 1 || database.port > 65535) {
    throw new Error('MYSQL_PORT must be an integer between 1 and 65535');
  }
  if (!Number.isInteger(database.connectionLimit) || database.connectionLimit < 1) {
    throw new Error('MYSQL_CONNECTION_LIMIT must be a positive integer');
  }
  if (!Number.isInteger(database.queueLimit) || database.queueLimit < 0) {
    throw new Error('MYSQL_QUEUE_LIMIT must be a non-negative integer');
  }
  if (adminDatabase) {
    if (!Number.isInteger(adminDatabase.port) || adminDatabase.port < 1 || adminDatabase.port > 65535) {
      throw new Error('MYSQL_ADMIN_PORT must be an integer between 1 and 65535');
    }
    if (!Number.isInteger(adminDatabase.connectionLimit) || adminDatabase.connectionLimit < 1) {
      throw new Error('MYSQL_ADMIN_CONNECTION_LIMIT must be a positive integer');
    }
    if (!Number.isInteger(adminDatabase.queueLimit) || adminDatabase.queueLimit < 0) {
      throw new Error('MYSQL_ADMIN_QUEUE_LIMIT must be a non-negative integer');
    }
  }
  if (!['development', 'test', 'production'].includes(env.NODE_ENV)) {
    throw new Error('NODE_ENV must be development, test, or production');
  }
  if (env.JWT_SECRET.length < 32) {
    throw new Error('JWT_SECRET must be at least 32 characters long');
  }
  if (!env.CORS_ORIGINS.length) {
    throw new Error('CORS_ORIGINS must contain "*" or a comma-separated origin list');
  }
  try {
    new URL(env.API_BASE_URL);
  } catch {
    throw new Error('API_BASE_URL must be a valid absolute URL');
  }
  parseBoolean('MYSQL_SSL');
  return env;
}

function validateSeedEnv() {
  const missing = [
    'DEMO_SHOP_EMAIL',
    'SEED_DEMO_PASSWORD',
    'SEED_SUPPORT_PASSWORD',
    'SEED_READONLY_PASSWORD',
  ]
    .filter((name) => process.env[name] === undefined || process.env[name] === '');
  if (missing.length) {
    throw new Error(`Missing required seed environment variables: ${missing.join(', ')}`);
  }
}

module.exports = {
  ...env,
  validateEnv,
  validateSeedEnv,
};
