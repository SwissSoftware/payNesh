# Design

## Context

See proposal.md for the motivation. Current state relevant to the approach:

- `deploy/cloud/tenant.sh generate` writes one `backend-<code>` service per running business into
  `compose.tenants.yml` (env: `POS_DB_URL`/`USER`/`PASSWORD`, `POS_BUSINESS_CODE`, `POS_PRINTING_DIRECT=false`,
  `POS_API_DOCS=false`, volume `images-<code>:/data/images`) and one Caddy site per business that proxies `/api/*` to
  that service. Suspended and trial-ended businesses get a static 503 site and no container.
- Each business has its own PostgreSQL database and role `pos_<code>`; `tenant.sh` writes `installation_license` and the
  admin PIN hash directly into that database with `psql`. Backups are per database and per image volume.
- The backend is Spring Boot with plain JDBC (`JdbcClient`, no JPA), Flyway at start-up, sessions, idempotency keys and
  bridge tokens in the database. It assumes one business per process in these places:
  - single `DataSource` and Flyway run (Spring Boot auto-configuration);
  - `InitialAdminSeeder` (`ApplicationRunner`) and `pos.initial-language`;
  - `pos.business-code` in `InstallationController`;
  - `pos.image-dir` in `ImageStore` and `LogoStore`;
  - in-memory state keyed by database ids or file names: `SettingsService.cachedFeatures`,
    `LogoRasters.rasters`, `BridgeTestPrints.slots`, `PrinterStatusMonitor` maps, `PrintWorker.busy`,
    `LoginAddressLimit` maps;
  - `BridgeScheduler` (claim expiry) and `PrintScheduler` (direct printing, off on hosted installations);
  - CORS origin list from `pos.cors-allowed-origins`.
- Measured: a backend uses 200–260 MB in normal operation, most of it framework, classes, and JIT code that would be
  shared.

## Goals / Non-Goals

**Goals:**
- One backend process can serve many businesses with the isolation guarantees of the `hosted-installations` spec.
- The same image and jar serve on-site, dedicated hosted, and shared hosted installations; only configuration differs.
- Gradual, reversible adoption: one business at a time, without data migration.
- Mistakes in tenant handling fail closed (no tenant → no database access) rather than falling back to some database.

**Non-Goals:**
- Horizontal scaling of one business across several processes (would need shared in-memory state; not needed at current
  load).
- Reducing PostgreSQL resources; the database server is already shared.

## Decisions

### D1: Database per business stays; only the JVM is shared

The shared backend keeps one database per business and routes each request to it.

Alternatives considered:
- *Shared schema with a `tenant_id` column on every table*: least memory per business, but every query, unique
  constraint, sequence (invoice numbers!) and migration would change, one missing `WHERE` leaks data, and per-business
  backup, restore, and deletion (spec requirements) become row-level exports. Rejected: large rewrite, weaker isolation,
  no meaningful saving over D1 because the database is already shared.
- *Schema per business in one database*: similar to D1 but forces moving existing data and changes backup scripts.
  Rejected: no benefit over separate databases, which already exist.
- *Keep one process per business and shrink it* (lower `mem_limit`, `-XX:TieredStopAtLevel=1`, Class Data Sharing,
  smaller thread pools): worth doing anyway for dedicated backends, but saves perhaps 30–40 %, not the factor of 5–10
  the shared backend gives. Recorded as a cheap complement, not an alternative (task 9.3).

Effect: existing businesses move without touching their data (D9), and a routing bug is limited to what one request can
reach — still serious, hence D3 and the tests in task 8.

### D2: Tenant context set from a trusted header written by Caddy

Each generated Caddy site for a shared business does `reverse_proxy backend-shared:8081 { header_up X-Paynesh-Business
<code> }`. Caddy overwrites any client value, and the backend is reachable only from the Docker network (unchanged).
A servlet filter, ordered before Spring Security and `IdempotencyFilter`, reads the header, looks the code up in the
registry (D4), and binds a `Tenant` to a `ScopedValue`/`ThreadLocal` for the request; it is cleared in `finally`.

The filter rejects requests from addresses outside the private ranges already trusted for `X-Forwarded-For`
(`forward-headers-strategy: native`), so a misconfigured port mapping cannot be used to pick a business.

Alternative: derive the code from the `Host` header. Rejected as primary source because it couples the backend to the
domain configuration and is easier to get wrong with proxies; the header is set at exactly one place that also decides
routing. The backend still checks that `Host` (if present) starts with `<code>.` as a defence in depth and logs a
mismatch.

### D3: Routing `DataSource`, fail closed

An `AbstractRoutingDataSource` returns the Hikari pool of the current tenant. With no tenant bound it throws
(`IllegalStateException("no business for this request")`); there is no default target in shared mode. All existing
`JdbcClient`, `JdbcTemplate` and transaction code stays unchanged because it already uses the single `DataSource`
bean.

Pools per business: `maximumPoolSize` 4, `minimumIdle` 0, `idleTimeout` 2 min, so idle businesses hold no connection.
PostgreSQL `max_connections` stays 300; documented formula in `cloud-operations.md`.

The bean wiring has two modes selected by `pos.tenancy` (`single` default, `shared`):
- `single`: today's auto-configured `DataSource` and Flyway, `pos.business-code`, `pos.image-dir` — on-site and
  dedicated hosted backends are unaffected.
- `shared`: Spring Boot `DataSource`/Flyway auto-configuration off; `TenantRegistry`, routing `DataSource`, per-tenant
  Flyway.

To keep one code path, `single` mode also binds one implicit `Tenant` (code from `pos.business-code`, image dir from
`pos.image-dir`) for every request and job, so components always ask `Tenants.current()` and never read the properties
directly.

### D4: Registry file generated by `tenant.sh`, reloaded by polling

`tenant.sh generate` writes `tenants/shared.json` (mode 0600, mounted read-only) with one entry per *running* shared
business: code, database URL, role, password, initial language. The backend re-reads it every 5 s (and at start) when
its modification time or hash changes, then:
- **added** → create pool, run Flyway, seed first admin, mark `ready` (or `failed` with reason);
- **removed** (suspended, trial ended, being restored, moved to dedicated, deleted) → stop routing (503), wait up to 10 s
  for running requests, close the pool, drop the tenant's in-memory state.

`tenant.sh` waits for the change via `https://<code>.<domain>/api/health` (present / gone) as it already does for
dedicated backends.

Alternatives: an internal admin HTTP endpoint (needs its own auth and is a new attack surface), or restart on every
change (violates "changes without restarting"). Polling a file is simple, survives backend restarts, and the file is the
single source of truth that `tenant.sh` already owns.

Suspend/trial-end keep being handled entirely by Caddy's 503 site; removing the business from the registry only frees
its pool.

### D5: Per-business start-up work

`TenantLifecycle.add(tenant)` runs, in this order and only for that tenant: Flyway `migrate` against its pool, the
logic of `InitialAdminSeeder` (refactored from `ApplicationRunner` into a callable service; in single mode still called
at start), then marks it ready. Additions run on one background thread one tenant at a time, so a start with 50
businesses does not open 50 pools at once; requests for a business that is not ready yet get 503 with `Retry-After`.

Failures are isolated per tenant (exception caught, logged with the code, tenant marked `failed`, health 503). The
one-time admin PIN is printed with the business code in the log line (`One-time PIN for baeren: 123456`) so
`tenant.sh` can grep it from the shared container's log.

### D6: Tenant-aware stateful components

Rather than scattering `Map<String, …>` keyed by tenant, a small `TenantScoped<T>` holder (map code → T, created
lazily, dropped on remove) replaces per-process fields:
- `SettingsService.cachedFeatures`, `LogoRasters.rasters`, `BridgeTestPrints.slots`, `PrinterStatusMonitor` maps,
  `PrintWorker.busy`, `LoginAddressLimit` maps (spec: limits per business).
- `ImageStore` and `LogoStore` resolve `imageRoot/<code>/` in shared mode (`pos.image-dir` is the root of all business
  directories), and the configured directory directly in single mode.
- `InstallationController` and the language default use the tenant's code and initial language.
- CORS: in shared mode the allowed origin is computed per request as `https://<code>.<domain>` (`pos.cloud-domain`).

Background work:
- `BridgeScheduler.tick()` iterates over ready tenants and runs `expireClaims()` inside each tenant's scope; one
  tenant's exception does not stop the loop.
- `PrintScheduler` stays off on hosted installations (`pos.printing.direct=false`); startup fails if `pos.tenancy=shared`
  and direct printing is on, because network printing from a shared server would reach the server's network, not the
  restaurant's.
- Any `Executor`/thread hand-off (e.g. `BridgeTestPrints` waits) captures and re-binds the tenant. A `TaskDecorator`
  is used for Spring executors; tests check that no code path reaches the `DataSource` without a tenant.

The tenant code goes into the logging MDC (`business=baeren`) for every request and job.

### D7: Shared backend sizing

`backend-shared` gets `POS_SHARED_BACKEND_MEMORY` (default `1536m`) and the JVM `MaxRAMPercentage=75` as today. Rough
budget: ~250 MB base + ~15–30 MB per active business (pool, caches, request buffers, PDF/Excel generation peaks).
Documented starting points: 1.5 GB up to 30 businesses, 3 GB up to 80. `POS_SIGNUP_MAX_ACTIVE` stays the operator's
knob; the docs give the new numbers.

Heavy operations (PDF invoices, Excel reports, image upload) are the realistic memory peaks; Tomcat's thread limit
(default 200) bounds concurrency. No per-tenant rate limiting in this change; see risks.

### D8: Images on one volume with a directory per business

Shared businesses store images in volume `images-shared` under `/data/images/<code>/`. The backup container mounts that
volume as `/images-shared` and backs up `/images-shared/<code>` for shared businesses and `/images/<code>` (old volume)
for dedicated ones, writing the same archive layout, so restores work across kinds. `restore.sh` takes the target path
from the business's kind.

### D9: Move between kinds (`tenant.sh move <code> shared|dedicated`)

1. Take a backup of that business (safety net).
2. Write `POS_BACKEND=shared|dedicated` into `tenants/<code>.env` and mark it `moving` so neither backend serves it.
3. `generate`, reload Caddy (503 page for that business), wait until the old backend is gone / the tenant is dropped.
4. Copy images from the old location to the new one (`docker run --rm -v images-<code>:/from -v images-shared:/to …`,
   preserving ownership).
5. Mark it active, `generate`, start/reload; wait for `https://<code>.<domain>/api/health`.
6. On failure: restore the previous `POS_BACKEND` value, `generate`, wait for health on the old backend, report. The
   old image volume is kept until the operator removes it (`move` prints the command), so a move back is instant.

Database, sessions (staff stay logged in), bridge tokens, and plan are untouched because the database does not move.

### D10: `update-all` with a shared backend

Builds once, then restarts `backend-shared` first and waits until every shared business reports ready or failed,
then restarts dedicated backends one after another as today. Failed businesses are listed. Because a bad release
affects all shared businesses at once, the docs tell the operator to try a new version first on the trial machine
(`selftest.sh`) and to take the backup before updating. A canary mode (second shared backend for a few businesses) is
out of scope.

## Risks / Trade-offs

- [Data shown to the wrong business by a routing bug] → fail-closed routing (D3), tenant only from Caddy's header (D2),
  per-business keys for all in-memory state (D6), an integration test suite that runs the same requests against two
  businesses with colliding ids and file names (task 8), and a startup guard against direct printing.
- [Crash, OOM or bad release takes down every shared business at once] → memory headroom and container restart policy;
  businesses that need stronger isolation stay `dedicated`; `move` back to dedicated works without data migration;
  update after backup and outside service hours as today.
- [Noisy neighbour: one business's large report slows others] → acceptable at the current scale; observable via MDC
  logs. Per-business concurrency limits can be added later without changing the specs.
- [All database passwords in one process and one file] → file mode 0600, read-only mount, not in the image; each role
  still reaches only its own database, so a leaked file is no worse than today's `tenants/*.env`.
- [Many pools exhaust PostgreSQL connections] → `minimumIdle 0`, max 4 per business, documented formula; dedicated
  backends keep 10.
- [Long start of the shared backend with many businesses, each migrating] → tenants become ready one by one; health per
  business; `update-all` waits for all.
- [Two code paths (single/shared) diverge] → single mode uses the same `Tenant` abstraction with one implicit tenant
  (D3), and the full existing test suite runs in single mode while the new isolation suite runs in shared mode.

## Migration Plan

1. Release the backend with `pos.tenancy` support; dedicated and on-site installations run unchanged (`single`).
2. Release the new `tenant.sh`: it adds the `backend-shared` service only when at least one business is `shared`;
   existing businesses have no `POS_BACKEND` value and count as `dedicated`.
3. Run `selftest.sh` (extended) on the trial machine.
4. In production: create a test business (shared), check it, then `move` one quiet business, observe memory for a few
   days, then move the rest one by one.
5. Rollback: `tenant.sh move <code> dedicated` per business; old image volumes are still there until removed. A full
   rollback of the release is possible as long as no business is `shared`.

## Open Questions

- Exact memory per business in the shared backend: measure in the self-test and after the first production moves and
  adjust the defaults in D7 and the docs.
- Whether to switch the default for *new registrations* (`signup.sh`) to shared immediately or after the first
  production weeks; this only changes a default value in `.env` (`POS_DEFAULT_BACKEND`).
