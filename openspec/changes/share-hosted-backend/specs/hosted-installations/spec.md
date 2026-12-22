# Spec Delta

## MODIFIED Requirements

### Requirement: One isolated installation per business
Each hosted business SHALL have its own database and its own image storage. A separate backend process per business is not required. No request to one business's subdomain SHALL read or change data of another business, and sessions, login limits and settings of one business SHALL have no effect on another.

#### Scenario: Data stays with its business
- **WHEN** an admin of business `baeren` logs in at `baeren.<domain>`
- **THEN** they see only the staff, menu, tables, orders and invoices of `baeren`

#### Scenario: Login does not cross businesses
- **WHEN** a waiter of business `sonne` tries to log in at `baeren.<domain>` with their username and PIN
- **THEN** the login fails with "invalid credentials"

#### Scenario: Session does not cross businesses
- **WHEN** a client sends the session token it received from `sonne.<domain>` with a request to `baeren.<domain>`
- **THEN** the request is rejected as not logged in

#### Scenario: Login limit stays with its business
- **WHEN** an address is blocked at `sonne.<domain>` after too many failed logins
- **THEN** a login from the same address at `baeren.<domain>` with correct credentials succeeds

#### Scenario: Images stay with their business
- **WHEN** `baeren` and `sonne` each upload an image for a menu item
- **THEN** each business shows only its own image, and requesting the image reference of `sonne` at `baeren.<domain>` finds nothing

### Requirement: Update all businesses
The operator SHALL be able to update all businesses to a new software version with one command. Each business's database SHALL be migrated when the backend starts. If the database of one business cannot be migrated or reached, that business SHALL answer as not available, the others SHALL run the new version, and the command SHALL report the failed business.

#### Scenario: Update reports a failure
- **WHEN** the operator updates all businesses and the database of `sonne` cannot be migrated
- **THEN** the command names `sonne` as failed, `sonne.<domain>` answers that the installation is not available, and all other businesses run the new version

## ADDED Requirements

### Requirement: Changes to one business do not interrupt the others
Creating, suspending, resuming, licensing, ending the trial of, or restoring one business SHALL NOT interrupt requests to any other business on the server.

#### Scenario: Create while others work
- **WHEN** the operator creates the business `linde` while waiters of `baeren` send orders
- **THEN** every order of `baeren` is accepted without error during the creation

#### Scenario: Restore while others work
- **WHEN** the operator restores `sonne` from a backup while waiters of `baeren` send orders
- **THEN** `sonne` is not available until the restore ends, and every order of `baeren` is accepted without error

### Requirement: Failure of one business's database is contained
When the database of one business is unreachable, requests to that business SHALL be answered as not available, and requests to all other businesses SHALL be served as usual.

#### Scenario: One database unreachable
- **WHEN** the database of `sonne` stops accepting connections
- **THEN** requests to `sonne.<domain>` get the "not available" answer, and `baeren.<domain>` keeps taking orders

#### Scenario: Database back
- **WHEN** the database of `sonne` accepts connections again
- **THEN** `sonne.<domain>` serves requests again without an operator action
