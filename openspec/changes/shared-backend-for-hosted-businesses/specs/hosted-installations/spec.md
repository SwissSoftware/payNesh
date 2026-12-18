# Spec Delta

## MODIFIED Requirements

### Requirement: One isolated installation per business
Each hosted business SHALL have its own database and its own image storage. Its backend process SHALL be either its own or a shared backend that serves several businesses. No request to one business's subdomain SHALL read or change data of another business, whichever backend serves it.

#### Scenario: Data stays with its business
- **WHEN** an admin of business `baeren` logs in at `baeren.<domain>`
- **THEN** they see only the staff, menu, tables, orders and invoices of `baeren`

#### Scenario: Login does not cross businesses
- **WHEN** a waiter of business `sonne` tries to log in at `baeren.<domain>` with their username and PIN
- **THEN** the login fails with "invalid credentials"

#### Scenario: Data stays with its business in a shared backend
- **GIVEN** `baeren` and `sonne` are served by the same shared backend and both have a printer with the same number and a menu image with the same file name
- **WHEN** an admin of `baeren` lists printers, opens the menu image, and loads the logo
- **THEN** they get the printer, image and logo of `baeren` only

#### Scenario: Session of one business not valid at another
- **GIVEN** `baeren` and `sonne` are served by the same shared backend
- **WHEN** a client sends a session token issued by `sonne` to `baeren.<domain>`
- **THEN** the request is rejected as not logged in

### Requirement: Update all businesses
The operator SHALL be able to update all businesses to a new software version with one command. Each business's database SHALL be migrated when its backend starts or, in a shared backend, when the business is loaded. If one business fails to start or to migrate, the others SHALL keep running and the command SHALL report the failed business.

#### Scenario: Update reports a failure
- **WHEN** the operator updates all businesses and the backend of `sonne` does not become healthy
- **THEN** the command names `sonne` as failed and all other businesses run the new version

#### Scenario: Migration failure in a shared backend
- **GIVEN** `baeren` and `sonne` are served by the same shared backend
- **WHEN** the operator updates all businesses and the migration of `sonne`'s database fails
- **THEN** the command names `sonne` as failed, `sonne` answers its requests with 503, and `baeren` runs the new version

## ADDED Requirements

### Requirement: Business identified by its subdomain only
A shared backend SHALL take the business of a request only from the subdomain the request arrived at. Values that a client sets in headers, query parameters, or the body SHALL NOT select a business.

#### Scenario: Forged business header ignored
- **WHEN** a client sends a request to `baeren.<domain>` with a header that names `sonne` as the business
- **THEN** the request is handled for `baeren`

### Requirement: Backend kind per business
The operator SHALL choose per business whether it runs in the shared backend or in a dedicated backend. A new business SHALL run in the shared backend unless the operator chooses otherwise. Existing businesses SHALL keep their dedicated backend until the operator moves them.

#### Scenario: New business in the shared backend
- **WHEN** the operator creates the business `tanne` without choosing a backend kind
- **THEN** `tanne` is served by the shared backend and `./tenant.sh list` shows it as `shared`

#### Scenario: Dedicated business on request
- **WHEN** the operator creates the business `linde` and asks for a dedicated backend
- **THEN** `linde` runs in its own backend process and `./tenant.sh list` shows it as `dedicated`

### Requirement: Move a business between backend kinds
The operator SHALL be able to move one business from a dedicated backend to the shared backend and back with one command. The move SHALL keep all data, staff PINs, plan, and print bridge pairings, SHALL interrupt only that business, and SHALL leave the business on its old backend if the new one does not become healthy.

#### Scenario: Move to the shared backend
- **WHEN** the operator moves `baeren` from its dedicated backend to the shared backend
- **THEN** `baeren` is unavailable for at most one minute, all its data is still there, staff log in with their existing PINs, and paired print bridges keep printing

#### Scenario: Failed move rolls back
- **WHEN** the operator moves `baeren` to the shared backend and `baeren` does not become healthy there
- **THEN** the command reports the failure and `baeren` runs again on its dedicated backend

### Requirement: Business changes without restarting the shared backend
Creating, suspending, resuming, restoring, ending the trial of, and removing a business served by the shared backend SHALL NOT interrupt the other businesses of that backend.

#### Scenario: Create while others work
- **GIVEN** waiters of `baeren` take orders on the shared backend
- **WHEN** the operator creates the business `tanne` in the shared backend
- **THEN** the requests of `baeren` keep succeeding while `tanne` is created

#### Scenario: Restore one business of the shared backend
- **WHEN** the operator restores `baeren` from a backup while `sonne` runs in the same shared backend
- **THEN** only `baeren` is unavailable during the restore, and `sonne` is unchanged and keeps answering

### Requirement: Health per business
Each hosted business SHALL report its own health at `https://<code>.<domain>/api/health`. A business whose database is unreachable or not migrated SHALL report itself as not healthy, while other businesses of the same shared backend report healthy.

#### Scenario: One business unhealthy
- **GIVEN** `baeren` and `sonne` are served by the same shared backend
- **WHEN** the database of `sonne` cannot be reached
- **THEN** `https://sonne.<domain>/api/health` does not answer `{"status":"UP"}` and `https://baeren.<domain>/api/health` does

### Requirement: Login limits per business
The limit of failed logins per client address SHALL count failures per business. Failed logins at one business SHALL NOT block an address at another business of the same shared backend.

#### Scenario: Blocked address at one business only
- **GIVEN** `baeren` and `sonne` are served by the same shared backend
- **WHEN** an address has 20 failed logins at `baeren` within 15 minutes
- **THEN** that address is blocked at `baeren` and can still log in at `sonne`
