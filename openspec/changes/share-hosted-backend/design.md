# Design

## Context

- The backend serves one business. `installation_settings` and `installation_license` each have exactly one row, and no
  table has a business column. All data access goes through `JdbcClient` (22 classes) on one `DataSource`, and
  transactions use Spring's JDBC transaction manager.
- Per-business values come from configuration today:
  - `pos.business-code`, read by `InstallationController`, `QrCodeController` and `GuestController`;
  - `pos.initial-language`, read by `InitialAdminSeeder`;
  - `pos.image-dir`, read by `ImageStore` and `LogoStore`;
  - the database URL, user and password.
- State held in memory for one business:
  - `SettingsService.cachedFeatures`;
  - `LoginAddressLimit` and `GuestAddressLimit` (per address);
  - `GuestOrderService.returnFetches`, keyed by order id;
  - `LogoRasters`;
  - `BridgeTestPrints.slots`, keyed by printer id.
- Background jobs on hosted installations:
  - `BridgeScheduler` expires bridge claims every second, with a claim timeout of 60 s;
  - `GuestOrderScheduler` reconciles every minute and removes guest names daily at 03:30;
  - `PrintScheduler` and `PrinterStatusMonitor` do not run, because `pos.printing.direct=false`.
- `InitialAdminSeeder` creates the first admin at startup and logs the one-time PIN. `tenant.sh create` reads that PIN
  from the backend's log.
- `deploy/cloud/`:
  - `tenants/<code>.env` holds `POS_TENANT_STATE`, `POS_DB_PASSWORD`, `POS_INITIAL_LANGUAGE`, …;
  - `tenant.sh generate` writes `compose.tenants.yml` (one `backend-<code>` per running business, volume `images-<code>`)
    and `caddy/<code>.caddy` (proxy `/api/*` to `backend-<code>:8081`, or a "not available"/"trial ended" page);
  - the backup container mounts the image volumes at `/images/<code>`.
- Change `tune-hosted-backend-resources` adds `POS_DB_POOL_SIZE` and the connection budget in `tenant.sh`. This design
  assumes that change is applied.

## Goals / Non-Goals

**Goals:**
- One backend process for all hosted businesses on a server. Memory grows by a few MB per business, not by a JVM.
- Keep a database, role and image directory per business, so backup, restore and isolation work as today.
- On-site installations and the existing tests keep running unchanged in single-business mode.

**Non-Goals:**
- A shared schema with a business column, or row-level security.
- Several backend replicas behind a load balancer. One process per server; several servers ("cells") are an operations
  topic for later.
- PgBouncer. It can be added later if the connection budget becomes the limit.
- Zero-downtime updates (blue/green). See Risks.

## Decisions

### D1: Business from the subdomain, set by Caddy

Each running business's Caddy snippet proxies `/api/*` to the shared `backend:8081` and sets
`header_up X-Pos-Business <code>`. That replaces any value the client sent. The backend reads only this header.

The backend is reachable only from Caddy: `compose.yml` puts `web` and `backend` on a network `edge`, and `backend`,
`postgres`, `portal` and `backup` on a network `db`. The portal can therefore not reach the backend and set the header
itself. The backend port is not published.

*Alternative:* derive the code from the `Host` header in the backend. Rejected because it ties the backend to the domain
layout and duplicates Caddy's site matching.

### D2: Business context as a `ScopedValue`, fail closed

- A servlet filter that runs before the authentication filter reads `X-Pos-Business` and looks up the business in the
  registry (D3). It binds a `BusinessContext` (code, state) for the request with `ScopedValue` (final in Java 25).
- An unknown code, or a business that is not running, gets the same `503` problem response Caddy uses for suspended
  businesses.
- Code that needs a business and finds none throws an exception instead of using a default. This applies to the routing
  data source, the image stores and the caches.

In single-business mode (no registry configured, i.e. on-site and in tests), a fixed context with the configured code
is bound, so all existing code paths and tests keep working.

*Alternative:* `ThreadLocal`. Rejected because a `ScopedValue` cannot leak to the next request on a pooled thread.

### D3: Registry read from `tenants/`, reload on demand

- The backend mounts `deploy/cloud/tenants/` read-only (`POS_TENANTS_DIR`). For each `<code>.env` it reads
  `POS_TENANT_STATE`, `POS_DB_PASSWORD` and `POS_INITIAL_LANGUAGE`. The role and database name follow `role_of`
  (`pos_<code>`).
- A business is running when its state is `active` or `creating`, as in `runs()` today. States `restoring` and
  `updating` are new and only make the backend stop serving the business.
- `tenant.sh` triggers a reload after every change with `POST /internal/businesses/reload` and reads the result with
  `GET /internal/businesses` (state, migration result, pool in use per business).
- Both endpoints listen on a separate management port (`POS_MANAGEMENT_PORT`, 8091). No network exposes that port, so
  `tenant.sh` calls it with `docker compose exec backend wget`.
- A periodic reload every 60 s covers manual edits.

*Alternative:* a registry table in a control database. Rejected because the env files are already the source of truth
for `tenant.sh`, `signup.sh` and the backup.

### D4: Routing data source with one lazy pool per business

- An `AbstractRoutingDataSource` returns the `HikariDataSource` of the current business. The pool is created on first
  use with `maximumPoolSize = POS_DB_POOL_SIZE`, `minimumIdle = 0`, `idleTimeout = 2 min` and `connectionTimeout = 5 s`.
  An idle business therefore holds no connection.
- Removing a business, or setting it to `restoring`, closes its pool and waits for running transactions. `DROP DATABASE`
  in restore then succeeds.
- If a business's pool cannot connect, that business is marked unavailable, and its requests get the `503` from D2.
  Other pools are not affected. A later request or the periodic reload tries again, which matches the spec "Database
  back".
- The JDBC transaction manager keeps working unchanged, because the business is fixed before a transaction starts.

The connection budget from `tune-hosted-backend-resources` stays: number of running businesses × pool size ≤
`max_connections` − reserve.

*Alternative:* one shared pool with `SET ROLE` or `\c` per request. Rejected because PostgreSQL cannot switch databases
on a connection.

### D5: Flyway and first admin per business

Spring Boot's Flyway auto-configuration is disabled in multi-business mode. After a business is loaded, the backend runs
`Flyway.configure().dataSource(<its pool>).migrate()`, and then the logic of `InitialAdminSeeder`, with that business's
initial language.

- At startup, all businesses are migrated in parallel with a small thread pool (`POS_MIGRATION_THREADS`, default 4). The
  health endpoint of a business answers `UP` only after its migration succeeded.
- A failed migration marks only that business as unavailable and is reported by `/internal/businesses`, so
  `update-all` can name it.
- The one-time PIN is logged with the business code (`Business baeren: first admin created …`), and `tenant.sh create`
  reads the line for its code.

### D6: Per-business resources and state

- **Images:** `ImageStore` and `LogoStore` resolve `<image-dir>/<code>/…` from the context. The hosted backend mounts
  one volume `images` at `/data/images`, so adding a business does not change the container. The backup container
  mounts the same volume at `/images`, so its paths `/images/<code>` stay the same.
- **Caches and limits:** each of the in-memory structures listed in Context becomes a map from business code to the
  existing structure, behind a small `PerBusiness<T>` helper. Entries are removed when a business is removed. Login and
  guest limits are counted per business and address, as the spec scenario "Login limit stays with its business"
  requires.
- **Schedulers:** `BridgeScheduler` and `GuestOrderScheduler` iterate over the running businesses and bind each one's
  context. In multi-business mode, bridge claim expiry runs every 10 s instead of every second. With a 60 s claim
  timeout, that delays marking a job unclear by at most 10 s, and it avoids one query per second for each business.
  The daily name removal runs per business, one after the other.
- **Business code:** `pos.business-code` is replaced by a `CurrentBusiness` bean that returns the context's code. In
  single-business mode it returns the configured value.
- **Logging:** the filter and the schedulers put the code into the MDC, and the log pattern shows it.

### D7: `tenant.sh` on the shared backend

- `generate` writes one static `backend` service (with `mem_limit: ${POS_BACKEND_MEMORY_SHARED:-1g}`, tuned in tasks)
  instead of one per business. It only rewrites Caddy snippets and triggers a reload. Caddy reloads its config without
  dropping connections.
- `create`: role and database as today, env file in state `creating`, reload. Then wait until `/internal/businesses`
  reports the business as migrated, set the name, read the PIN, set state `active` and reload.
- `suspend`, `resume`, `license`, `extend-trial` and `end-trial` change the state, regenerate the Caddy snippets and
  trigger a reload. No container is started or stopped.
- `restore`: state `restoring` and reload, so the pool is closed. Then restore the database and the image directory, go
  back to the previous state and reload. On failure, the previous state is restored, as today.
- `update-all`: build, `docker compose up -d backend`, then check `/internal/businesses` and `https_health` for each
  business, report failures and exit non-zero.
- `migrate-to-shared` (one-time):
  1. back up all businesses;
  2. copy every `images-<code>` volume into `images/<code>`;
  3. stop the `backend-<code>` containers and start the shared backend;
  4. check health per business.
  The old volumes are kept until the operator removes them with `--cleanup`.

## Risks / Trade-offs

- [Bug in business resolution exposes data of another business] → fail closed (D2). A dedicated integration test suite
  runs two businesses in one backend and checks every scenario of "One isolated installation per business", plus a
  request without context for each repository area. Separate database roles stay in place, so a wrong pool can only ever
  reach the database it was opened for.
- [An update makes all businesses unavailable at once, about 20–40 s instead of one by one] → the docs recommend
  `update-all` outside opening hours (e.g. 03:00–06:00). The app already shows "not available" and retries.
  Blue/green comes later if needed.
- [A memory leak or overload in one process affects all businesses] → container memory limit and
  `restart: unless-stopped`; heap and pool usage per business in `/internal/businesses`. Expensive endpoints (PDF,
  export) are already per request.
- [Startup time grows with the number of businesses because of migrations] → parallel migration, and businesses with
  nothing to migrate cost only one Flyway query. The health check of a business waits only for that business.
- [Many businesses active at the same time hold many connections] → `minimumIdle = 0` plus the connection budget.
  PgBouncer if a cell grows past a few hundred businesses.

## Migration Plan

1. Release a backend that runs in single-business mode exactly as before, and in multi-business mode when
   `POS_TENANTS_DIR` is set.
2. On a trial server (`.test`), run `selftest.sh` with the shared backend, then `tenant.sh migrate-to-shared` on a copy
   of a server with per-business backends.
3. Production: announce a short downtime outside opening hours and run `tenant.sh migrate-to-shared`. Check every
   business with `tenant.sh list`.
4. Rollback: check out the previous release of `deploy/cloud/`, run `tenant.sh generate` and
   `docker compose up -d --remove-orphans`. The databases are unchanged, and the old `images-<code>` volumes are still
   there until `--cleanup`. Images uploaded after the migration must be copied back with the rollback note in
   `docs/cloud-operations.md`.

## Open Questions

- Default `POS_BACKEND_MEMORY_SHARED` and `POS_MIGRATION_THREADS`: set from the measurement in task 6.2. That does not
  change the approach.
