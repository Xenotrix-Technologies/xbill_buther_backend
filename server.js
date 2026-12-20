const env = require('./src/config/env');

async function startServer() {
  env.validateEnv();
  const { initDb } = require('./src/shared/database/database');
  await initDb();
  const app = require('./src/app');

  return new Promise((resolve, reject) => {
    const server = app.listen(env.PORT, env.APP_HOST, () => {
      console.log(`XenoBiz backend running on ${env.APP_HOST}:${env.PORT}`);
      resolve(server);
    });
    server.once('error', reject);
  });
}

if (require.main === module) {
  startServer().catch((error) => {
    console.error('Backend startup failed:', error);
    process.exitCode = 1;
  });
} else {
  env.validateEnv();
  module.exports = require('./src/app');
}

module.exports.startServer = startServer;
