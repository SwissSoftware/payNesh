# Spec Delta

## ADDED Requirements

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
