# hosted-installations Specification

## Purpose

Lets the operator run the installations of many businesses on one hosted server, each fully separated from the others and reachable from the internet under its own subdomain.

## Requirements

### Requirement: One isolated installation per business
Each hosted business SHALL have its own installation with its own database, its own image storage and its own backend process. No request to one business's subdomain SHALL read or change data of another business.

#### Scenario: Data stays with its business
- **WHEN** an admin of business `baeren` logs in at `baeren.<domain>`
- **THEN** they see only the staff, menu, tables, orders and invoices of `baeren`

#### Scenario: Login does not cross businesses
- **WHEN** a waiter of business `sonne` tries to log in at `baeren.<domain>` with their username and PIN
- **THEN** the login fails with "invalid credentials"

### Requirement: Subdomain with a public certificate
Each hosted business SHALL be reachable at `https://<code>.<domain>` with a publicly trusted certificate. HTTP requests SHALL be redirected to HTTPS. Devices SHALL NOT need to install any certificate.

#### Scenario: Browser without setup
- **WHEN** a phone that never connected before opens `https://baeren.<domain>/`
- **THEN** the login screen appears without a certificate warning

#### Scenario: Unknown subdomain
- **WHEN** someone opens a subdomain that belongs to no business
- **THEN** no installation answers and no data of any business is shown

### Requirement: Business codes
A business code SHALL consist of 3 to 30 lower-case letters, digits or hyphens, SHALL start with a letter, and SHALL be unique on the server. A code SHALL NOT be reused for another business while the old business's data still exists.

#### Scenario: Invalid code rejected
- **WHEN** the operator creates a business with the code `Bären 1`
- **THEN** creation fails with a message describing the allowed characters

#### Scenario: Duplicate code rejected
- **WHEN** the operator creates a business with the code `baeren` and `baeren` already exists
- **THEN** creation fails and the existing business is unchanged

### Requirement: Create a business
The operator SHALL be able to create a business with one command, given its code and display name. The command SHALL set up the installation, make it reachable under its subdomain, create the first admin account, and print the one-time admin PIN once.

#### Scenario: New business ready to use
- **WHEN** the operator creates the business `baeren` with the name "Restaurant Bären"
- **THEN** `https://baeren.<domain>/api/health` answers `{"status":"UP"}`, the command prints a one-time PIN for `admin`, and logging in with it works

### Requirement: Update all businesses
The operator SHALL be able to update all businesses to a new software version with one command. Each business's database SHALL be migrated when its backend starts. If one business fails to start, the others SHALL keep running and the command SHALL report the failed business.

#### Scenario: Update reports a failure
- **WHEN** the operator updates all businesses and the backend of `sonne` does not become healthy
- **THEN** the command names `sonne` as failed and all other businesses run the new version

### Requirement: Suspend and resume a business
The operator SHALL be able to suspend a business and resume it later. While suspended, its subdomain SHALL answer with a page saying the installation is not available, and its data SHALL be kept.

#### Scenario: Suspended business
- **WHEN** the operator suspends `baeren` and a waiter then opens the app
- **THEN** the app cannot log in and shows that the installation is not available, and after resuming, all data of `baeren` is still there

### Requirement: Daily backup per business
Each business's database and images SHALL be backed up daily to storage outside the hosted server. Backups older than the configured number of days SHALL be deleted. A failed backup of one business SHALL be reported and SHALL NOT stop the backups of the others.

#### Scenario: Backups written for every business
- **WHEN** the daily backup has run on a server with the businesses `baeren` and `sonne`
- **THEN** the backup storage contains a new database backup and a new image backup for each of them

### Requirement: Restore a single business
The operator SHALL be able to restore one business from one of its backups. The restore SHALL replace only that business's data and images, and SHALL leave the business unchanged if it fails.

#### Scenario: Restore one business
- **WHEN** the operator restores `baeren` from its backup of last night
- **THEN** `baeren` shows the data of that backup and `sonne` is unchanged

### Requirement: Business name for the app
Each hosted installation SHALL answer an unauthenticated request for its business name, so that the app can confirm a business code before login. The answer SHALL contain only the business name and the business language, so that the app can show the login screen in that language.

#### Scenario: Business name without login
- **WHEN** a client without a session requests the business name of `baeren`
- **THEN** it receives "Restaurant Bären" and the business language `de`, and no other data

### Requirement: API description not public on hosted installations
Hosted installations SHALL NOT serve the API description to clients without a session.

#### Scenario: API description closed
- **WHEN** someone without a session requests the API description of a hosted business
- **THEN** the request is rejected

### Requirement: Capacity check before creating a business
Creating a business SHALL be refused before anything is set up when the server's database connection limit would not
cover all running businesses plus the new one and a reserve for operations. The message SHALL say that the server is
full and name the setting to raise. Existing businesses SHALL stay unchanged.

#### Scenario: Server full
- **WHEN** the operator creates the business `linde` and the running businesses already use the connection budget
- **THEN** creation fails with a message that the server has no database connections left, no role, database or
  subdomain for `linde` exists, and all other businesses keep running

#### Scenario: Room left
- **WHEN** the operator creates the business `linde` and the budget still covers it
- **THEN** the business is created as before and its backend becomes healthy

#### Scenario: Self-service signup on a full server
- **WHEN** a signup is confirmed while the server's connection budget is used up
- **THEN** no business is created and the registration waits, as it does when the configured maximum of active
  businesses is reached
