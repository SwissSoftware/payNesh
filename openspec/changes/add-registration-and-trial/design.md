# Design

## Context

See proposal.md for the motivation. What shapes the approach:

- One backend container and one database per hosted business. `deploy/cloud/tenants/<code>.env` is the registry;
  `tenant.sh` generates Compose and Caddy files from it (change `cloud-hosting`, D1-D3). Self-registration and licences
  were explicitly left out there.
- `tenant.sh` needs Docker and the PostgreSQL superuser. It has no lock, and a `create` that stops half-way cannot be
  continued.
- The registry file is the `env_file` of the backend, so every change to it recreates the container (about 30 s outage).
- `InitialAdminSeeder` creates `admin` with a random 6-digit PIN and writes it to the log. Nothing forces a PIN change.
  PINs are hashed with Argon2id (`PinService`, Spring's `defaultsForSpringSecurity_v5_8`).
- The bare domain only answers `/health`. A suspended business answers `503` for `/api/*`; the app maps every `503` at
  code entry to "not available" (`app/lib/auth/business.dart`).
- The business language also decides the default terms (`SettingsRepository.updateLanguageAndTerms`).

Decided by the operator: provisioning is fully automatic, an ended trial is suspended at once, and licences are handled
by request and invoice.

## Goals / Non-Goals

**Goals:**
- The service reachable from the internet never gets Docker or superuser rights.
- Licence activation does not interrupt a running business.
- Trials end correctly even if the registration service is down.

**Non-Goals:**
- Several servers, a queue product, or a web interface for the operator.
- Changing the isolation model of `cloud-hosting`.

## Decisions

### D1: Separate registration service and host worker, coupled only through a database

```
  Internet
     |
  Caddy -- <domain>/register, /confirm, /licence --> portal (Spring Boot) --> SMTP
     |                                                  |
     |                                            DB paynesh_portal
     |                                                  |
     +-- <code>.<domain> --> backend-<code>      signup.sh run (host, systemd timer, every minute)
                                                        |
                                                  tenant.sh create / end-trial --> Docker, PostgreSQL
```

- **portal**: new Maven project `portal/`, same Spring Boot and Java version as `backend/`. Own database and role
  `paynesh_portal`. It writes confirmed registrations as jobs and sends all e-mails.
- **worker**: `deploy/cloud/signup.sh run`, started by a systemd timer. It reads jobs with `psql` through
  `docker compose exec`, as `tenant.sh` does, and opens no port.
- *Alternatives:* portal with the Docker socket (a flaw in a public form would give root on the server with all
  businesses' data); a profile in the POS backend (mixes public forms with business code and migrations); a hosted form
  tool plus manual creation (not automatic).

### D2: Server-rendered pages instead of Flutter

The pages are Thymeleaf templates with message bundles for the five languages, like the backend's `i18n/`. They load
fast on phones, work from e-mail links, need no second Flutter build and change without a store release. The app opens
`https://<domain>/register?lang=<app language>` with the existing `url_launcher`.

- The business-code screen asks `GET https://<domain>/signup-info` (`{"enabled":true}`) before it shows the link. If the
  request fails, no link is shown.
- Pages set `Referrer-Policy: no-referrer` and a strict Content-Security-Policy, because links carry tokens.
- *Alternative:* a native form in the app. Confirmation would still happen in the browser, and an account created inside
  an iOS app requires account deletion inside the app (App Store guideline 5.1.1).

### D3: Registration states and tokens

```
  submitted --confirm + PIN--> confirmed --worker--> provisioning --> ready
      |                           |                       |
      | 48 h: link expired        | limit reached         | failed twice
      | 7 days: row deleted       v                       v
      |                        waiting --> (confirmed)   failed --signup.sh retry--> (confirmed)
```

- Confirmation and licence tokens have 256 random bits. The confirmation token is stored only as SHA-256. The licence
  token is derived as HMAC of business code and a per-business version with a server secret, so every e-mail can contain
  the same link without storing it.
- Confirming is a `POST` with the PIN; the `GET` only shows the form.
- The code is reserved by a partial unique index over open registrations and released when the link expires.
- The worker mirrors all codes of the registry and all existing `pos_*` databases into `known_code`, so codes of
  businesses created by hand are rejected in the form. `tenant.sh create` stays the final check.
- Reserved names: `www`, `api`, `app`, `admin`, `mail`, `smtp`, `imap`, `ftp`, `ns1`, `ns2`, `status`, `support`,
  `help`, `portal`, `register`, `licence`, `license`, `test`, `demo`, `paynesh`; extendable by configuration.

### D4: The PIN travels as a hash, never by e-mail

The portal hashes the PIN with the same Argon2id settings. The worker passes the hash to `tenant.sh create` on standard
input, and `tenant.sh` sets it on the `admin` row by SQL after the backend is healthy, as it already does for the business
name. The random PIN from the seeder log becomes invalid. The portal then deletes the hash. A shared test vector checked
in both projects catches differing hash settings.

- *Alternative:* e-mail the one-time PIN. Mailboxes keep it forever, and nothing forces admins to change it.

### D5: Plan in its own file, mirrored in two databases

- `tenants/<code>.plan` holds `POS_PLAN` (`trial`/`licensed`) and `POS_VALID_UNTIL` (date or empty). It is the source of
  truth. No file means licensed without a last day, which covers existing businesses. It is separate from the `.env`
  file so that a change does not recreate the backend.
- `tenant.sh` copies it into the new single-row table `installation_license` of the business (migration `V26`), after
  create, licence, extension and restore. The backend reads the row on each request, without a cache.
- The worker copies plan, last day and state into `hosted_business` of the portal, which drives the e-mails.
- `GET /admin/license` returns plan, last day, remaining days and the licence link, for admins only. Without a row (on-site)
  it returns no plan. The link is written by the worker through `tenant.sh`, so the backend needs no portal secret.
- *Alternative:* the backend asks the portal. It would add a runtime dependency and credentials between the services.

### D6: The worker ends trials

- Each run ends all trials whose last day has passed, once it is 05:00 or later (Europe/Zurich). That is after the
  03:30 backup, so a fresh backup exists, and after late service.
- New state `trial-ended` next to `active` and `suspended`. `tenant.sh` generates a page in the business language with a
  link to `https://<domain>/licence`. `/api/*` answers `503` with the extra member `"code":"trial_ended"`, in the style of
  the existing `feature_disabled`. The app maps this code to its own text at code entry and at login.
- `resume` refuses `trial-ended`, and also a trial whose last day has passed.
- The timer runs even when registration is off, so trials end in that case too.

### D7: `tenant.sh` becomes safe for automation

- **Lock:** every changing command takes `flock` on `deploy/cloud/.lock` and waits up to 15 minutes. `signup.sh` calls
  `tenant.sh` and does not hold the lock itself. Commands called within `tenant.sh` do not take it again.
- **Resumable create:** the registry file is written first with state `creating`; role, database, start, name, PIN and plan
  are each repeatable. `create --continue <code>` goes on from there. Without `--continue`, an existing code still fails.
- **New options and commands:** `create --trial <days> --language <code> --admin-pin-hash-stdin`, `license <code>
  <date|unlimited>`, `extend-trial <code> <date>`, `end-trial <code>`; `list` also shows plan and last day.
- **Language:** `POS_INITIAL_LANGUAGE` is read by the backend only while the database has no staff, and sets language and
  terms through the existing service.
- **Untrusted names:** business names now come from the internet and end up in an env file, where Compose expands `$` and
  treats quotes and `#` specially. Portal and `tenant.sh` both allow only letters, digits, spaces and `& ' . , - ( ) / + !`,
  up to 80 characters. Values go to `psql` only as variables, never inside SQL text.

### D8: Limits

- `POS_SIGNUP_MAX_ACTIVE` (default 15) counts businesses in state `active` or `creating`; `POS_SIGNUP_MAX_PER_DAY`
  (default 5) counts installations created automatically. The worker checks both before each job.
- PostgreSQL gets `max_connections=300`. With the default pool of 10 connections per backend, the default of 100 would be
  used up by about 10 businesses.
- Per-address limit and hidden field in the portal, in memory, like `LoginAddressLimit`. The client address comes from
  Caddy in the same way as in the backend.

### D9: E-mails through an outbox

E-mails are stored in an `outbox` table in the same transaction as the event and sent by a scheduler with increasing
delays for up to 24 hours. A unique key of business, kind and last day prevents duplicates and allows new reminders after
an extension. E-mails are plain text with a simple HTML version, without tracking or external images.

### D10: Switching on and deployment

- `POS_SIGNUP_ENABLED=false` by default. `signup.sh setup` checks the required values (SMTP, operator address, terms and
  privacy URLs, secret), creates database and role, and installs the timer.
- The portal is a Compose service with the profile `signup` and a limit of 384 MB. `tenant.sh generate` writes
  `caddy/signup.portal` only when it is enabled, and the bare-domain block imports `*.portal`. `/health` stays as it is.
- `backup.sh` also dumps `paynesh_portal`, and the `tenants/*.plan` files are included in that backup.

## Risks / Trade-offs

- [Each trial uses 512 MB for 30 days, also if nobody uses it] → Limits from D8; suspended trials free the memory. If
  demand grows, the shared backend described in `cloud-hosting` D1 is the next step.
- [Suspension blocks the customer from their own data, including invoices] → Reminders name the date and recommend
  exporting before the end; the operator can extend with one command. The terms have to mention it.
- [Someone uses several e-mail addresses for repeated trials] → Accepted; the operator sees each new trial by e-mail and
  can suspend it.
- [E-mails land in spam] → SPF, DKIM and DMARC are a setup step, and the confirmation page names the sender address.
- [Creating a business recreates the backup container because its volumes change] → The worker creates nothing while a
  backup is running (marker file written by `backup.sh`).
- [The worker runs with Docker rights on data from the internet] → It only reads validated fields, calls fixed commands
  with quoted arguments, and `tenant.sh` validates again.
- [Data of ended trials is kept without a limit, which conflicts with data minimisation] → The docs describe manual
  deletion, and `signup.sh list` shows how long a trial has been over. Automatic deletion can follow.
- [Apple could object to the licence button] → Not shown in the iOS app. Android and web open a request form without
  prices or payment.

## Migration Plan

1. Update the server with registration off: `tenant.sh update-all`. Migration `V26` adds an empty table; all businesses
   count as licensed.
2. Publish terms and privacy policy, set up the SMTP account with SPF, DKIM and DMARC, and fill in `.env`.
3. Run `signup.sh setup` and register a test business with a one-day trial through to its end and a licence.
4. Publish the app version with the registration link. It shows the link only when the server offers registration.
5. Rollback: set `POS_SIGNUP_ENABLED=false` and run `tenant.sh generate`. Existing trials keep running and still end. To
   stop automatic ending as well, disable the timer.

## Open Questions

- Prices and licence models: the form only collects the request. `POS_PRICING_URL` can link to a price page as soon as
  there is one.
- Final texts of the terms and the privacy policy. They are needed before switching on, not for building.
