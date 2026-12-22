# Tasks

## 1. Backend: pool size and memory measurement

- [x] 1.1 Add `spring.datasource.hikari.maximum-pool-size: ${POS_DB_POOL_SIZE:10}` and `minimum-idle: ${POS_DB_POOL_MIN_IDLE:10}` to `application.yml` (design D1). Document both variables in the README's list of backend settings. Verify that `./mvnw test` passes and that a test with `POS_DB_POOL_SIZE=3` sees `HikariDataSource.getMaximumPoolSize() == 3`
- [x] 1.2 Write a small load script (`deploy/cloud/loadtest.sh` or a JUnit/Testcontainers test, whichever fits the existing test setup). It simulates one restaurant at peak: 6 devices sending orders and payments in parallel for 5 minutes, the bridge polling, plus one QR-code PDF, one CSV export and one image upload. Verify that it runs against a local backend and reports request latencies
- [x] 1.3 Run the script against a backend container with pool 3, `JAVA_TOOL_OPTIONS` as in design D3, and several memory limits (512, 384, 320 MB). Record steady-state RSS (`docker stats`), the maximum latency and any Hikari timeout. Choose `POS_BACKEND_MEMORY` per design D3. Verify there is no OOM kill and no connection timeout at the chosen value, and write the numbers into the "Server" section of `docs/cloud-operations.md`

## 2. Hosted deployment: connection budget and JVM options

- [x] 2.1 Add `POS_PG_MAX_CONNECTIONS` (default 300), `POS_BACKEND_DB_POOL` (default 3) and `POS_BACKEND_JAVA_OPTS` (default from design D3) to `.env.example`. In `compose.yml`, pass `max_connections` from the variable. In `tenant.sh generate`, set `POS_DB_POOL_SIZE`, `POS_DB_POOL_MIN_IDLE=1`, `JAVA_TOOL_OPTIONS` and the new `POS_BACKEND_MEMORY` default per backend. Verify that `docker compose config` shows the values and that a backend started with them logs `Picked up JAVA_TOOL_OPTIONS`
- [x] 2.2 Add a connection budget function to `lib.sh` (design D2). Call it in `create` before any role, database or file is created, and in `resume`, `license` and `extend-trial` before a backend is started. Show used and available connections in `list`. Verify with `selftest.sh`, after lowering `POS_PG_MAX_CONNECTIONS` so that exactly two businesses fit: the third `create` fails with the "server full" message, leaves no role, database, env file or Caddy file behind, and the first two stay healthy
- [x] 2.3 Use the budget function in `room_for` in `signup.sh`. Verify with `selftest.sh` that a confirmed registration on a full server stays waiting and is created after a business is suspended
- [x] 2.4 Update `docs/cloud-operations.md`: server sizing table (businesses per 8/16/32 GB with the measured values), the new `.env` settings, the restart of PostgreSQL after changing `POS_PG_MAX_CONNECTIONS`, and the "server full" message with what to do. Verify every documented command was run in 2.1–2.3

## 3. Integration check

- [x] 3.1 On a trial setup (`.test` domain, `selftest.sh`), create as many businesses as the default budget allows on a 16 GB machine or VM, run the load script against two of them at once, and check `free -m` and `docker stats`. Verify that all businesses are healthy, no container was OOM-killed, and the numbers match the sizing table in the docs
