# Tasks

## 1. Safe management commands (`deploy/cloud`)

- [x] 1.1 Add the lock to all changing `tenant.sh` commands (D7); verify in `selftest.sh` that two parallel `create` calls both succeed one after the other
- [x] 1.2 Validate business names in `tenant.sh create` against the allowed characters (D7); verify in `selftest.sh` that names with `$`, quotes, backslash and line break fail without creating anything
- [x] 1.3 Make `create` repeatable with state `creating` and `create --continue`; verify in `selftest.sh` by stopping after the database step and continuing to a working login
- [x] 1.4 Set `max_connections=300` for PostgreSQL in `compose.yml` (D8); verify with `SHOW max_connections` in `selftest.sh`
- [x] 1.5 Document lock, name rules and `--continue` in `docs/cloud-operations.md`; verify each documented command runs as written on the trial setup

## 2. Plan and licence status in the backend

- [x] 2.1 Add migration `V26__installation_license.sql` (plan, last day, licence link, at most one row); verify with `MigrationTest` and `UpgradeMigrationTest`
- [x] 2.2 Add `GET /admin/license` with plan, last day, remaining days and link; verify with tests for trial, licence, no row, waiter forbidden, and a changed row visible without restart
- [x] 2.3 Read `POS_INITIAL_LANGUAGE` on an empty database and set language and terms; verify with a test for `fr` and a test that existing installations do not change
- [x] 2.4 Regenerate `docs/api/openapi.json`; verify `OpenApiTest` passes

## 3. Plan, trial end and licence commands

- [x] 3.1 Read and write `tenants/<code>.plan`, copy it into `installation_license` after create and restore, and show plan and last day in `list` (D5); verify in `selftest.sh` that a business without a plan file is listed as licensed and that a restore keeps the plan
- [x] 3.2 Add `create --trial --language --admin-pin-hash-stdin` (D4); verify in `selftest.sh` that login works with the given PIN and not with the PIN from the log
- [x] 3.3 Add `license` and `extend-trial`, including resume and the check for past dates; verify in `selftest.sh` that activation on a running trial does not change the container ID and that a suspended business is reachable again
- [x] 3.4 Add `end-trial`, state `trial-ended`, its page and the `503` with `code: trial_ended`, and the refusal in `resume` (D6); verify status, code and page text in `selftest.sh`
- [x] 3.5 Document plan, trial and licence commands and the manual deletion of old trials in `docs/cloud-operations.md`; verify the documented commands on the trial setup

## 4. Registration service: foundation

- [x] 4.1 Create the Maven project `portal/` with Dockerfile, health endpoint and Testcontainers setup, and add a CI job with the same lint and test steps as the backend; verify the CI job passes
- [x] 4.2 Add the schema for registrations, known codes, hosted businesses, licence requests and outbox (D3, D5, D9); verify with a migration test including the unique reservation of codes
- [x] 4.3 Add the outbox with SMTP sending, retries and duplicate protection (D9); verify with tests against a fake SMTP server for sending, retry after failure and no second e-mail for the same key
- [x] 4.4 Add message bundles in the five languages for pages and e-mails; verify with a consistency test that all bundles have the same keys
- [x] 4.5 Add the limit per client address, the hidden field and the security headers; verify with tests for the sixth request, a filled hidden field and the headers on every page

## 5. Registration and confirmation

- [x] 5.1 Build `/register` with validation, code suggestion, availability and reserved names, language switch and accepted terms version; verify with tests for every scenario of "Public registration form", "Choice of the business code" and "Language of the registration"
- [x] 5.2 Handle known e-mail addresses with the same page and a different e-mail; verify with a test that both responses are identical and no second registration exists
- [x] 5.3 Build `/confirm` with PIN entry, single use and 48-hour validity; verify with tests that `GET` does not confirm, expired links free the code, and the PIN appears in no e-mail or log
- [x] 5.4 Add the shared Argon2id test vector to `backend/` and `portal/`; verify both `PinServiceTest` and the portal test accept it
- [x] 5.5 Build the progress page with the states being set up, waiting, delayed and ready; verify with one test per state
- [x] 5.6 Delete unconfirmed registrations after 7 days and the PIN hash once ready; verify with tests using a fixed clock
- [x] 5.7 Add `GET /signup-info`; verify with a test

## 6. Automatic provisioning

- [x] 6.1 Write `signup.sh` with `setup`, `run`, `list` and `retry`, a systemd service and timer, and the new values in `.env.example`; verify that `setup` fails with a clear message for each missing required value
- [x] 6.2 Add the portal as Compose service with profile `signup` and generate `caddy/signup.portal` (D10); verify in `selftest.sh` that the bare domain answers as before while off and shows the form while on
- [x] 6.3 Provision confirmed registrations in `signup.sh run` with both limits, waiting order, one automatic retry and a pause during backups (D8); verify in `selftest.sh` a full run from form to login, a waiting registration that continues after a suspension, and a failure that does not block the next one
- [x] 6.4 Mirror codes, plan and state to the portal, write the licence link to the businesses, and end due trials from 05:00 (D5, D6); verify in `selftest.sh` with an adjustable date
- [x] 6.5 Send access, waiting and delay e-mails to the registrant and the operator e-mails for new, waiting and failed registrations; verify recipients, language and content with tests
- [x] 6.6 Back up and restore `paynesh_portal` and the plan files in `backup.sh` and `restore.sh`; verify in `selftest.sh`
- [ ] 6.7 Document setup, SPF/DKIM/DMARC, limits, failures, retry and switching off in `docs/cloud-operations.md`; verify by following the guide on a fresh trial server

## 7. Reminders and licence request

- [x] 7.1 Send the trial reminders 7 days and 1 day before the end and the message after the end, with the advice to export data; verify with a fixed clock, including extension and licensed businesses
- [x] 7.2 Build `/licence` with the personal link, billing details and update of an open request; verify with tests for every scenario of "Licence request"
- [x] 7.3 Build the form for sending the link again with an identical answer in all cases; verify with tests for a right and a wrong address
- [x] 7.4 Confirm an activated licence to the contact and close the open request; verify with a test that changes the mirrored plan
- [x] 7.5 Inform the operator 30 and 7 days before and after the end of a licence; verify with a fixed clock that no business is suspended

## 8. App

- [x] 8.1 Show "Register a new business" on the business-code screen when `/signup-info` reports it, opening the browser in the app language; verify with widget tests for on, off and unreachable
- [x] 8.2 Map `code: trial_ended` to its own message at code entry and at login and keep the saved business; verify in `business_connection_test.dart` and `login_test.dart`
- [x] 8.3 Show the trial banner for admins in `HomeShell` with a licence button on Android and web, reloaded together with the settings; verify with widget tests for admin, waiter, station, licensed, on-site and iOS
- [x] 8.4 Check the banner at phone width with large text; verify in `phone_usability_test.dart` that nothing overflows or is covered
- [x] 8.5 Add the texts in the five languages; verify with `l10n_smoke_test.dart` and `flutter analyze`

## 9. Integration

- [ ] 9.1 Run the whole flow in the CI `cloud` job: register, confirm, log in, trial ends, request a licence, activate, log in with unchanged data; verify the job passes
- [ ] 9.2 Check the flow in the app on an Android device and an iPhone against the trial server; verify the registration link, banner and ended-trial message on both
