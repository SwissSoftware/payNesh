# Design

## Context

- The backend uses Spring Boot's default HikariCP pool (10 connections), because `application.yml` sets no pool
  options. All data access goes through `JdbcClient`.
- `deploy/cloud/compose.yml` starts PostgreSQL with `max_connections=300`. `tenant.sh generate` writes one service
  `backend-<code>` per running business with `mem_limit: ${POS_BACKEND_MEMORY:-512m}`.
- `backend/Dockerfile` starts the JVM with `-XX:MaxRAMPercentage=75 -XX:+UseCompactObjectHeaders`. That gives a heap of
  about 384 MB at 512 MB. According to `docs/cloud-operations.md`, a backend uses about 200–260 MB.
- On hosted installations, direct printing is off. So `PrintScheduler` and `PrinterStatusMonitor` do not run. Only
  `BridgeScheduler` (every second) and `GuestOrderScheduler` (every minute) touch the database regularly.
- `signup.sh` creates businesses only while `room_for` allows it (`POS_SIGNUP_MAX_ACTIVE`, `POS_SIGNUP_MAX_PER_DAY`).

## Goals / Non-Goals

**Goals:**
- Remove the connection limit at about 29 businesses.
- Lower the memory per business to a measured value, without changing on-site installations.

**Non-Goals:**
- One backend for several businesses (change `share-hosted-backend`).
- PgBouncer or another connection proxy.
- GraalVM native images.

## Decisions

### D1: Pool size from the environment, small on hosted installations

`application.yml` sets `spring.datasource.hikari.maximum-pool-size: ${POS_DB_POOL_SIZE:10}` and
`minimum-idle: ${POS_DB_POOL_MIN_IDLE:10}`. These are today's values, so on-site behaviour does not change.
`tenant.sh generate` sets `POS_DB_POOL_SIZE` from `.env` (`POS_BACKEND_DB_POOL`, default 3) and `POS_DB_POOL_MIN_IDLE=1`.

Why 3: a restaurant has a few devices that send short transactions. The busiest moments are an order sent from several
phones at once plus the bridge poll. A request that waits for a connection waits at most Hikari's `connection-timeout`
(30 s), and the measurement in task 1.3 checks that this does not happen under a realistic load.

*Alternative:* a fixed size of 2. Rejected because a long report or export would then block order taking.

### D2: Connection budget in `tenant.sh`

- `.env` gets `POS_PG_MAX_CONNECTIONS` (default 300). `compose.yml` passes it as `-c max_connections=...`.
- `tenant.sh` computes `budget = max_connections - reserve`. The reserve covers the backup, `psql_admin`, the portal
  pool and `superuser_reserved_connections`, and is fixed at 20.
- Every business in state `active` or `creating` counts with its pool size. A suspended or ended business does not.
- `create` checks `(count + 1) × pool ≤ budget` before it creates a role or database, and fails with
  "server full: no database connections left (raise POS_PG_MAX_CONNECTIONS or POS_BACKEND_DB_POOL)".
- `resume`, `license` and `extend-trial` start a backend again, so they run the same check.
- `room_for` in `signup.sh` calls the same function. A confirmed registration then waits, as it does over
  `POS_SIGNUP_MAX_ACTIVE`.
- `list` shows the used and available connections.

With the defaults this gives (300 − 20) / 3 = 93 businesses. Raising `POS_PG_MAX_CONNECTIONS` to 500 gives 160. Each
idle PostgreSQL connection costs a few MB, which the server sizing in the docs accounts for.

*Alternative:* only raise `max_connections`. Rejected because the failure would still appear only as a backend that
never becomes healthy.

### D3: JVM options for hosted backends through `JAVA_TOOL_OPTIONS`

The Dockerfile stays as it is. `tenant.sh generate` sets `JAVA_TOOL_OPTIONS` from `.env` `POS_BACKEND_JAVA_OPTS`, with
the default `-XX:+UseSerialGC -Xss512k -XX:MaxMetaspaceSize=128m -XX:ReservedCodeCacheSize=48m`. The JVM reads
`JAVA_TOOL_OPTIONS` itself, and on-site installations never set it.

Serial GC has the lowest overhead for small heaps with a single active core. The application has little load, so pauses
of a few milliseconds do not matter.

The new default for `POS_BACKEND_MEMORY` is set only after the measurement in task 1.3: the steady-state usage after
load, plus 25 % headroom, rounded up to 32 MB. The expected value is 320–384 MB.

*Alternative:* `-XX:TieredStopAtLevel=1`. Rejected for now because it slows down reports. It can be added via
`POS_BACKEND_JAVA_OPTS` if the measurement shows a real gain.

## Risks / Trade-offs

- [Pool too small under load: requests wait] → load test in task 1.3. Operators can raise `POS_BACKEND_DB_POOL` without
  rebuilding.
- [Memory limit too tight: container OOM-killed during an export or a PDF] → the measurement includes a QR-code PDF, a
  CSV export and an image upload. On a kill, `restart: unless-stopped` restarts the backend, and `list` shows it.
- [More businesses per server: one server failure hits more customers] → unchanged risk class. The daily off-server
  backups stay in place.

## Migration Plan

1. Deploy the new backend image and the scripts. `tenant.sh generate` and `update-all` restart the backends with the new
   pool, JVM options and memory limit.
2. PostgreSQL picks up a changed `POS_PG_MAX_CONNECTIONS` only after a restart (`docker compose up -d postgres`), which
   the update instructions in the docs mention.
3. Rollback: set `POS_BACKEND_DB_POOL=10`, an empty `POS_BACKEND_JAVA_OPTS` and `POS_BACKEND_MEMORY=512m` in `.env`,
   then run `./tenant.sh update-all --no-pull`.
