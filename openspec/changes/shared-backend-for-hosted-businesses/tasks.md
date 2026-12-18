# Tasks

## 1. Tenant abstraction in single mode (no behaviour change)

- [x] 1.1 Add `Tenant` (code, image dir, initial language), `Tenants.current()` bound per request and per scheduled job, and `pos.tenancy` (`single` default) that binds one implicit tenant from `pos.business-code`, `pos.image-dir`, `pos.initial-language` (D3); verify the full existing backend test suite passes unchanged
- [x] 1.2 Switch `InstallationController`, `ImageStore`, `LogoStore`, and the initial-language handling to `Tenants.current()` instead of reading properties; verify `HealthControllerTest`, image, logo, and installation tests pass
- [x] 1.3 Add `TenantScoped<T>` and move `SettingsService.cachedFeatures`, `LogoRasters`, `BridgeTestPrints`, `PrinterStatusMonitor`, `PrintWorker.busy`, and `LoginAddressLimit` state into it (D6); verify with unit tests that two tenants with the same printer id, logo ref, and address get separate entries, and that `LoginAddressLimitTest` passes
- [x] 1.4 Refactor `InitialAdminSeeder` into a service called per tenant (still once at start in single mode) and include the business code in the one-time-PIN log line, keeping the existing pattern parseable by `tenant.sh`; verify the first-login test and `tenant.sh create` PIN extraction in `selftest.sh`
- [x] 1.5 Add a `TaskDecorator`/hand-off helper that carries the tenant into executor threads and put the business code into the logging MDC; verify with a test that a task submitted inside a tenant scope sees that tenant and a log line contains `business=<code>`

## 2. Shared mode: registry, routing, and lifecycle

- [x] 2.1 Add `TenantRegistry` that reads `pos.tenants-file` (JSON: code, db url, user, password, initial language) at start and every 5 s on change (D4); verify with tests for add, remove, changed password, malformed file (keeps the last good state and logs an error)
- [x] 2.2 Add the routing `DataSource` with one Hikari pool per tenant (max 4, min idle 0, idle timeout 2 min) that throws without a tenant, and disable Boot's `DataSource`/Flyway auto-configuration when `pos.tenancy=shared` (D3); verify with a test that a query outside a tenant scope fails and one inside goes to the right database
- [x] 2.3 Add `TenantLifecycle`: per-tenant Flyway migrate, admin seeding, ready/failed state, one tenant at a time on a background thread; on removal stop routing, drain up to 10 s, close the pool, drop `TenantScoped` entries (D5); verify with Testcontainers tests for two tenants, a failing migration in one (other stays ready), and removal closing the pool
- [x] 2.4 Add the tenant filter: read `X-Paynesh-Business` only from trusted proxy addresses, reject unknown codes with 404 and not-ready tenants with 503 + `Retry-After`, check `Host` prefix as defence in depth, order before security and idempotency filters (D2); verify with tests for forged header from an untrusted address, unknown code, not-ready code, and host mismatch logging
- [x] 2.5 Make `/health` per tenant in shared mode (UP only when the tenant is ready and its pool answers) and keep a process health endpoint for the container healthcheck; verify with a test where one tenant's database is stopped
- [x] 2.6 Compute the CORS origin per request as `https://<code>.<pos.cloud-domain>` in shared mode; verify with a test that `baeren`'s origin is allowed for `baeren` and rejected for `sonne`
- [x] 2.7 Run `BridgeScheduler` for every ready tenant inside its scope, isolate exceptions, and fail start-up when `pos.tenancy=shared` with `pos.printing.direct=true` (D6); verify with tests that claims expire in both tenants and that one failing tenant does not stop the other
- [x] 2.8 Store images under `<pos.image-dir>/<code>/` in shared mode, creating the directory on first write (D8); verify with a test that the same image ref in two tenants resolves to different files

## 3. Isolation test suite (shared mode)

- [x] 3.1 Add a Testcontainers suite with two tenants (`baeren`, `sonne`) in one context whose data collides on ids, usernames, image refs, and printer numbers; verify every spec scenario of "One isolated installation per business" (data, login, session token, images, logos, printers, bridge token) passes
- [x] 3.2 Add tests for "Login limits per business" and "Business identified by its subdomain only"; verify they pass
- [x] 3.3 Add an architecture test that no production class reads `pos.business-code`, `pos.image-dir`, or `pos.initial-language` outside the tenant setup; verify it fails when such a read is added
- [x] 3.4 Run the whole existing backend suite once in shared mode with a single registered tenant (profile or parameterised context); verify it passes, then add it to CI

## 4. Image and deployment of the shared backend

- [ ] 4.1 Mount the registry file and the `images-shared` volume, set `POS_TENANCY=shared`, `POS_TENANTS_FILE`, `POS_CLOUD_DOMAIN`, `POS_PRINTING_DIRECT=false`, `POS_API_DOCS=false`, and `POS_SHARED_BACKEND_MEMORY` (default `1536m`) for a `backend-shared` service generated only when at least one business is shared; verify `tenant.sh generate` output for no, one, and several shared businesses in `selftest.sh`
- [ ] 4.2 Generate Caddy sites for shared businesses with `reverse_proxy backend-shared:8081` and `header_up X-Paynesh-Business <code>` (client value overwritten); verify in `selftest.sh` that a request with a forged header to `baeren` is served for `baeren`
- [ ] 4.3 Write `tenants/shared.json` (mode 0600) from `generate` with all running shared businesses; verify file content and mode in `selftest.sh`

## 5. `tenant.sh` commands for both kinds

- [ ] 5.1 Add `POS_BACKEND=shared|dedicated` per business (missing = dedicated), `POS_DEFAULT_BACKEND` in `.env` (default `shared` for new businesses), `create --dedicated|--shared`, and a backend column in `list`; verify in `selftest.sh` that old businesses list as dedicated and a new one as shared
- [ ] 5.2 Make `create` (including `--continue` and `--admin-pin-hash-stdin`) work for shared businesses: wait for per-business health instead of a container, read the PIN line with the business code from `backend-shared` logs; verify in `selftest.sh` that login with the printed PIN works and another shared business keeps answering during the creation
- [ ] 5.3 Make `suspend`, `resume`, `end-trial`, `license`, and `extend-trial` work for shared businesses by regenerating the registry and Caddy without restarting `backend-shared`; verify in `selftest.sh` that the container ID of `backend-shared` does not change and the other shared business keeps answering
- [ ] 5.4 Make `restore` work for shared businesses: remove from registry, wait for the tenant to be dropped, restore database and `images-shared/<code>`, add back, wait for health (D8); verify in `selftest.sh` that only the restored business is unavailable and its data matches the backup
- [ ] 5.5 Adapt the backup container to back up `images-shared/<code>` for shared businesses with the same archive names; verify in `selftest.sh` that backup and restore work for both kinds and across a move
- [ ] 5.6 Adapt `update-all`: restart `backend-shared` once, wait for every shared business ready or failed, then dedicated backends as today, list all failures (D10); verify in `selftest.sh` with a forced migration failure in one shared business
- [ ] 5.7 Add `move <code> shared|dedicated` with backup, image copy, health wait, and rollback to the old kind on failure (D9); verify in `selftest.sh` a move each way with data, PIN login, and bridge token intact, and a forced failure that leaves the business on its old backend
- [ ] 5.8 Make `signup.sh` use `POS_DEFAULT_BACKEND` for new registrations and count shared businesses in `POS_SIGNUP_MAX_ACTIVE`; verify the registration path in `selftest.sh` creates a shared business

## 6. Documentation

- [ ] 6.1 Update `docs/cloud-operations.md`: architecture picture with `backend-shared`, memory sizing (D7), connection formula, `POS_DEFAULT_BACKEND`, `create --dedicated`, `move`, restore and update behaviour of shared businesses, deleting an old trial for both kinds, and the trade-off (shared blast radius vs. cost); verify every new command runs as written on the trial setup
- [x] 6.2 Update `README.md` (layout and hosted installations paragraph) and the backend settings list (`POS_TENANCY`, `POS_TENANTS_FILE`, `POS_CLOUD_DOMAIN`); verify the links resolve

## 7. Integration and measurement

- [ ] 7.1 Run the extended `selftest.sh` end to end with three shared and one dedicated business in CI; verify it passes
- [ ] 7.2 Measure memory of `backend-shared` with 1, 10, and 30 businesses under a scripted load (logins, orders, an invoice PDF and a report each) and record the numbers in `docs/cloud-operations.md`; adjust the defaults of `POS_SHARED_BACKEND_MEMORY` if needed
- [ ] 7.3 Try JVM options for dedicated backends (`-XX:TieredStopAtLevel=1`, CDS archive) and keep them only if the self-test passes and memory drops measurably; record the result in the docs

## Workflow follow-up

- In production: create a shared test business, then move existing businesses one at a time as described in design.md "Migration Plan".
- Archive the change after review and the first production moves.
