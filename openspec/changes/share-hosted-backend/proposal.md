# Proposal

## Why

Hosted installations run one Spring Boot backend per business (change `cloud-hosting`, design D1). Memory, update time and
container count grow linearly with the number of businesses: about 100 businesses need around 50 GB of RAM, and 1000
businesses are not feasible on reasonable hardware. PayNesh wants to stay cheap and still sell "data in Switzerland/EU",
where RAM costs more. The `cloud-hosting` design already named "one backend for all with a routing data source" as the
later path once there are many businesses. This change takes that path.

Each business keeps its own database. "Every customer has their own database" stays true and remains a selling point.

## What Changes

- **BREAKING (operations):** on a hosted server, one backend process serves all businesses. The business of a request
  comes from its subdomain. The per-business backend containers `backend-<code>` go away. On-site installations are
  unchanged: one backend, one database, no business registry.
- The backend reads the business registry at runtime. It picks up created, suspended, resumed and restored businesses
  without a restart, so changing one business never interrupts the others.
- Each business still has its own database and role, its own image directory and its own data. Sessions, login limits,
  caches and background jobs are kept per business.
- Database migrations run per business. If one business's database fails to migrate or is unreachable, only that
  business answers "not available", and the others keep working.
- `tenant.sh` keeps its commands (create, suspend, resume, license, update-all, backup, restore, …) but drives the shared
  backend. A new `migrate-to-shared` command moves an existing server.
- `update-all` restarts one process instead of one per business, so all businesses are briefly unavailable at the same
  time during an update. The docs recommend running it outside opening hours.

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `hosted-installations`: "One isolated installation per business" no longer requires a separate backend process per
  business, only separate database, images and data. "Update all businesses" changes from restarting each business to
  migrating each business's database inside one restart. New requirement: changes to one business do not interrupt
  the others.

## Impact

- Backend:
  - new business context (request filter, routing data source with one small pool per business, registry reader);
  - Flyway and first-admin seeding run per business;
  - `ImageStore`, `LogoStore`, `SettingsService` (feature cache), `LoginAddressLimit`, `GuestAddressLimit`,
    `GuestOrderService`, `LogoRasters`, `BridgeTestPrints`, `BridgeScheduler`, `GuestOrderScheduler`,
    `InstallationController`, `QrCodeController` and `GuestController` read the current business instead of one
    configured value.
- `deploy/cloud/`: `compose.yml` (one `backend` service, separate networks), `tenant.sh` and `lib.sh` (generate,
  create, suspend/resume, update-all, restore, list, new `migrate-to-shared`), the Caddy snippets per business, the
  backup image layout, `selftest.sh`.
- `docs/cloud-operations.md` and the README's layout and production sections.
- Builds on change `tune-hosted-backend-resources` (pool size and connection budget). The budget then counts pools in
  one process instead of one per container.
- App, portal and on-site deployment: no change.
