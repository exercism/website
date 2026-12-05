# Running the Exercism Application

## Prerequisites and Environment Setup

- Install Ruby 4.0.7 (REQUIRED - other versions will cause dependency conflicts)
- Install Node.js (validated with v20.19.4) and pnpm 12 or later (`package.json` pins the exact version)
- Install MySQL 5.7, Redis, and Docker
- macOS: `brew install libgit2 cmake pkg-config anycable-go hivemind node pnpm mysql redis docker`
- Ubuntu: `sudo apt-get install software-properties-common libmariadb-dev cmake ruby-dev ruby-bundler ruby-railties libvips nodejs mysql-server redis-server docker.io`, then install pnpm (https://pnpm.io/installation)

## Bootstrap Dependencies

- Install Ruby dependencies: `bundle config set --local path 'vendor/bundle' && bundle install`
  - **TIMING: Takes 15-20 minutes due to native extensions (grpc, skylight, etc.). NEVER CANCEL.**
  - **WARNING: Requires Ruby 4.0.7 exactly - will fail with version mismatch**
- Install JavaScript dependencies: `pnpm install`
  - **LIMITATION: Requires NPM_TOKEN for private packages (@juliangarnierorg/anime-beta)**
  - **WORKAROUND: In CI, the token is provided via secrets.NPM_TOKEN**
  - If authentication fails, document this limitation - some JS builds may not work

## Database and Services Setup

- Configure MySQL database:

  ```sql
  CREATE USER 'exercism'@'localhost' IDENTIFIED BY 'exercism';
  CREATE DATABASE exercism_development;
  ALTER DATABASE exercism_development CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
  GRANT ALL PRIVILEGES ON exercism_development.* TO 'exercism'@'localhost';
  CREATE DATABASE exercism_test;
  ALTER DATABASE exercism_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
  GRANT ALL PRIVILEGES ON exercism_test.* TO 'exercism'@'localhost';
  GRANT ALL PRIVILEGES ON `exercism\_test\_%`.* TO 'exercism'@'localhost';
  ```

- `MYSQL_TEST_DATABASE` sets the name of the MySQL test database (default `exercism_test`), for running the suite against a database that other checkouts don't use.

- To run on Postgres instead of MySQL, set `DATABASE_ADAPTER=postgresql` (or `database_adapter: postgresql` in `Exercism.config`). Without either, the app uses MySQL. The Postgres databases are `exercism_pg_development` and `exercism_pg_test`, so they never clash with the MySQL ones:

  ```sql
  CREATE ROLE exercism LOGIN CREATEDB PASSWORD 'exercism';
  ```

  ```bash
  DATABASE_ADAPTER=postgresql bin/rails db:create db:schema:load
  ```

  `POSTGRES_HOST`, `POSTGRES_PORT` and `POSTGRES_USER` override the defaults (or set `postgres_master_endpoint`, `postgres_port` and `postgres_username` in the config). The password is `Exercism.secrets.postgres_password` in every environment: `exercism` in the gem's development, test and CI settings, and the `postgres_password` key of the `config` secret in production. `db/schema.rb` is dumped from MySQL and loads on Postgres through `lib/postgres_schema_compat.rb`. Code that needs different SQL on each database goes through `lib/database_adapter.rb`.

- To build a Postgres database for a data copy (such as DMS), load the tables only, copy the data, then finish the schema. `POSTGRES_DATABASE` sets the database name.

  ```bash
  SCHEMA_TABLES_ONLY=1 DATABASE_ADAPTER=postgresql bin/rails db:schema:load   # tables, columns and primary keys
  # ... copy the data ...
  DATABASE_ADAPTER=postgresql bin/rails postgres:finish_schema                # indexes, then foreign keys, then validation
  DATABASE_ADAPTER=postgresql bin/rails 'postgres:finish_schema[indexes]'     # or one phase: indexes, foreign_keys, validate
  ```

  The finish step uses `CREATE INDEX CONCURRENTLY IF NOT EXISTS`, adds foreign keys as `NOT VALID` and validates them afterwards. It can be rerun, and drops invalid indexes left by an interrupted build. `MAINTENANCE_WORK_MEM` (default `1GB`) sets the session's `maintenance_work_mem`.

- Start required Docker services:

  ```bash
  docker run -dp 3042:8080 -p 3040:4566 -p 3041:4566 localstack/localstack:2.3.2
  docker run -dp 9200:9200 -e "discovery.type=single-node" opensearchproject/opensearch:2.11.0
  ```

- Run Exercism-specific setup:
  ```bash
  EXERCISM_ENV=development bundle exec setup_exercism_config
  EXERCISM_ENV=development bundle exec setup_exercism_local_aws
  ```
  - **NOTE: Must run every time Docker services restart**

## Build Assets

- Build CSS: `pnpm build:css`
  - **TIMING: Initial build ~2-3 minutes, watch mode for development**
- Build JavaScript: `pnpm build`
  - **TIMING: Initial build ~3-5 minutes, watch mode for development**
- Rails asset compilation: `bundle exec rails assets:precompile` (production)

## Running Tests

- Ruby tests: `bundle exec rails test`
  - **TIMING: Takes 10-15 minutes for full suite. NEVER CANCEL.**
  - **CI runs tests in parallel batches of 50 files each**
- JavaScript tests: `pnpm test`
  - **TIMING: Takes 2-3 minutes**
- System tests: `bundle exec rails test test/system`
  - **TIMING: Takes 15-20 minutes with browser automation. NEVER CANCEL.**
  - **Requires Chrome/Selenium setup**

## Linting and Code Quality

- Ruby linting: `bundle exec rubocop --except Metrics`
  - Auto-fix: `bundle exec rubocop --except Metrics -a`
- JavaScript linting: `npx eslint app/javascript`
- HAML linting: `bundle exec haml-lint`
- **ALWAYS run linting before committing or CI will fail**

## Running the Development Server

Use `./bin/dev` to orchestrate all services:

```bash
./bin/dev
```

This script automatically:

- Clears built assets
- Starts required Docker services (LocalStack and OpenSearch)
- Installs JavaScript dependencies
- Runs all services via Procfile.dev using hivemind

### Manual startup (all platforms)

**NOTE: This is very rarely necessary - use `./bin/dev` instead.**

```bash
# Terminal 1: Rails server
bundle exec rails server -p 3020

# Terminal 2: AnyCable
bundle exec anycable

# Terminal 3: Sidekiq
bundle exec sidekiq

# Terminal 4: WebSocket server
anycable-go --host='local.exercism.io' --rpc_host='local.exercism.io:50051' --port=3334

# Terminal 5: CSS build (watch mode)
pnpm build:css --watch

# Terminal 6: JavaScript build (watch mode)
pnpm build --watch
```
