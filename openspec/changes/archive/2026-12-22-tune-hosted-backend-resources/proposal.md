# Proposal

## Why

Each hosted business runs its own backend with the default connection pool of 10 database connections, and the shared
PostgreSQL allows 300. The 29th or 30th business therefore cannot start, long before memory runs out. Each backend also
gets 512 MB, although it uses about 200–260 MB (`docs/cloud-operations.md`). Hosting stays affordable only if one server
carries as many businesses as possible, especially with Swiss hosting, which costs more per GB.

This is the short-term step for the current architecture (one backend per business). The structural step, one backend for
all businesses, is the separate change `share-hosted-backend`.

## What Changes

- Make the backend's connection pool size configurable. On-site installations keep today's size, and hosted backends get
  a small pool that fits a restaurant's load.
- Make PostgreSQL's connection limit on the hosted server configurable.
- `tenant.sh create` (and the self-service signup that uses it) refuses a new business with a clear message when the
  connection budget of the server would be exceeded. This replaces a backend that never becomes healthy.
- Hosted backends get JVM options aimed at a small memory footprint. The default memory limit per business is lowered to
  a measured value.
- `docs/cloud-operations.md` states the new capacity per server size.

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `hosted-installations`: new requirement that creating a business is refused up front when the server's database
  connections would not be enough for it.

## Impact

- `backend/src/main/resources/application.yml`: pool settings from environment variables.
- `backend/Dockerfile`: no change to the entrypoint. Hosted options come in through `JAVA_TOOL_OPTIONS`.
- `deploy/cloud/compose.yml`, `.env.example`, `tenant.sh` (generate, create, list), `selftest.sh`.
- `docs/cloud-operations.md`, section "Server".
- On-site installations (`deploy/docker-compose.yml`) are unchanged.
