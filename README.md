# XenoBiz Backend

## Architecture

The backend is organized as a modular monolith. Each business domain owns its routes, controllers, services, and repositories under `src/modules/<domain>/`. `src/modules/index.js` registers the domain routers, while `src/app.js` composes the Express application. Shared infrastructure such as database access and middleware lives under `src/shared/`; `server.js` validates configuration, initializes the database, and starts the HTTP server.

Keep domain-specific behavior inside its module. Put only cross-domain infrastructure and reusable concerns in `src/shared/`.

## Configuration

Copy `.env.example` to `.env` and set values for your environment. The application does not provide production credential defaults:

- `APP_HOST`, `PORT`, `NODE_ENV`, `API_BASE_URL`, and `CORS_ORIGINS` configure the HTTP server and browser access.
- `MYSQL_*` configure the MySQL 8.0.16+ connection. If desired, `MYSQL_ADMIN_*` can configure a separate database for admin records.
- `JWT_SECRET` must be at least 32 characters; `JWT_EXPIRES_IN` sets token lifetime.
- `ADMIN_INITIAL_*` configure the initial administrator created by migration/seed scripts.
- `DEMO_SHOP_EMAIL`, `SEED_DEMO_PASSWORD`, `SEED_SUPPORT_PASSWORD`, and `SEED_READONLY_PASSWORD` are required by the demo seed script.

Use unique, strong passwords and a generated JWT secret. Never commit `.env` or put real credentials in source files.

## Database setup

Create the application database before starting the server. Then initialize the schema and start the backend:

```sh
npm install
npm run db:migrate
npm start
```

To load sample/demo data, configure the seed variables above and run `npm run db:seed`. Seeded accounts use those environment-provided passwords; the script does not print passwords.

The schema initializer creates tables and indexes if they do not already exist. Existing PostgreSQL databases must be migrated separately; changing connection settings does not convert or copy existing data. Back up data before any manual migration.
