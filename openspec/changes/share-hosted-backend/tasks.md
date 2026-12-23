# Tasks

## 1. Backend: business context and registry

- [x] 1.1 Add `BusinessContext` (`ScopedValue`), the `CurrentBusiness` bean and the single-business default bound from `pos.business-code` when `POS_TENANTS_DIR` is empty (design D2). Verify that the full existing test suite passes unchanged in single-business mode
- [x] 1.2 Add the registry reader for `tenants/*.env` (state, password, initial language, role `pos_<code>`), with periodic reload, and the management port with `GET /internal/businesses` and `POST /internal/businesses/reload` (design D3). Verify with unit tests for parsing, states (`active`, `creating`, `suspended`, `trial-ended`, `restoring`, `updating`) and reload, and with a test that the endpoints are not reachable on the API port
- [x] 1.3 Add the filter that reads `X-Pos-Business` before authentication, binds the context and answers `503` (same problem body as Caddy's suspended page) for unknown or non-running businesses. Put the code into the MDC and the log pattern. Verify with controller tests: no header, unknown code, suspended code, running code

## 2. Backend: data source, migrations, first admin

- [x] 2.1 Add the routing data source with one lazy Hikari pool per business (`minimumIdle 0`, idle timeout 2 min, connection timeout 5 s), closing pools on remove or `restoring`, and marking a business unavailable when its pool cannot connect (design D4). Verify with a Testcontainers test with two databases: queries go to the right database, no context throws, a stopped second database gives `503` for it only, and it recovers after the database is back
- [x] 2.2 Disable Flyway auto-configuration in multi-business mode. Migrate per business at load in parallel (`POS_MIGRATION_THREADS`), report the result in `/internal/businesses`, and make `/api/health` per business `UP` only after a successful migration (design D5). Verify with a test where one database has a conflicting table: that business is reported failed and answers `503`, and the other answers `UP`
- [x] 2.3 Run the first-admin seeding per business after migration with that business's initial language, and log the PIN line with the business code. Verify with a test that two new businesses each get an admin and a log line with their own code

## 3. Backend: per-business resources and jobs

- [x] 3.1 Make `ImageStore` and `LogoStore` resolve `<image-dir>/<code>/` in multi-business mode (design D6). Verify with a test for the scenario "Images stay with their business"
- [x] 3.2 Add the `PerBusiness<T>` helper and use it for `SettingsService` features, `LoginAddressLimit`, `GuestAddressLimit`, `GuestOrderService.returnFetches`, `LogoRasters` and `BridgeTestPrints`. Drop entries when a business is removed. Verify with tests for "Login limit stays with its business" and for a feature switched on in one business only
- [x] 3.3 Replace `@Value("${pos.business-code}")` in `InstallationController`, `QrCodeController` and `GuestController` with `CurrentBusiness`. Verify with tests that `GET /installation` and the QR-code PDF use the code of the requesting business
- [x] 3.4 Make `BridgeScheduler` and `GuestOrderScheduler` iterate over the running businesses with each one's context. In multi-business mode, bridge claim expiry runs every 10 s. Verify with a test that an expired claim in each of two businesses is marked unclear, and that a failing business does not stop the loop
- [x] 3.5 Add the isolation test suite: two businesses in one backend, covering every scenario of "One isolated installation per business" and "Failure of one business's database is contained", and one call per controller area (menu, orders, tables, invoices, staff, reports, guest, payment webhook) checking that only the requesting business's data is read or changed. Verify that `./mvnw test` passes, including `javac -Xlint:all`

## 4. Hosted deployment

- [x] 4.1 Rewrite `compose.yml` with one `backend` service (`POS_TENANTS_DIR`, read-only `tenants/` mount, `images` volume, management port, `POS_BACKEND_MEMORY_SHARED`) and the `edge` and `db` networks (design D1). Make the backup container mount the `images` volume at `/images`. Verify with `docker compose config`, and check that the `portal` container cannot reach `backend:8081`
- [x] 4.2 Change `tenant.sh generate`: Caddy snippets proxy to `backend:8081` with `header_up X-Pos-Business <code>`, no `compose.tenants.yml` with backends, reload after generation (design D7). Verify that a client-sent `X-Pos-Business: sonne` at `baeren.<domain>` still reaches `baeren`
- [x] 4.3 Adapt `create`, `suspend`, `resume`, `license`, `extend-trial`, `end-trial`, `list` and `restore` to state changes plus reload, using `/internal/businesses` instead of container health. Verify with `selftest.sh` (extend it), including the scenarios "Create while others work" and "Restore while others work", with orders sent to `baeren` in a loop during both
- [x] 4.4 Adapt `update-all` to one restart plus a per-business health report and a non-zero exit on failure. Verify with `selftest.sh` by breaking one business's database (e.g. a conflicting table): it is named as failed, its subdomain answers "not available", and the others run
- [x] 4.5 Add `migrate-to-shared [--cleanup]` (backup, copy `images-<code>` to `images/<code>`, stop old backends, start the shared one, check health, keep old volumes until `--cleanup`). Verify on a trial setup that was created with the previous release: all businesses keep their data, images and logins
- [x] 4.6 Update `docs/cloud-operations.md` (architecture diagram, server sizing for the shared backend, `update-all` outside opening hours, `migrate-to-shared`, rollback) and the README's layout and production sections. Verify every documented command was run in 4.2–4.5

## 5. On-site regression

- [x] 5.1 Start `deploy/docker-compose.yml` (on-site) with the new image and run the app's login, order and print paths. Verify that nothing in on-site behaviour changed and that no `X-Pos-Business` header is needed

## 6. Integration check

- [ ] 6.1 On a trial server with at least 50 businesses created by `selftest.sh`, run the load script from `tune-hosted-backend-resources` against five businesses at once. Verify that all businesses are healthy, latencies stay as in the per-business setup, and no connection timeout occurs
- [ ] 6.2 Measure RSS of the shared backend with 10, 50 and 200 businesses (idle and under load). Set the defaults for `POS_BACKEND_MEMORY_SHARED` and `POS_MIGRATION_THREADS`, and write the numbers into the sizing table in `docs/cloud-operations.md`. Verify that the documented values hold in a rerun of 6.1
