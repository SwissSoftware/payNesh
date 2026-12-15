# Spec Delta

## MODIFIED Requirements

### Requirement: Suspend and resume a business
The operator SHALL be able to suspend a business and resume it later. While suspended, its subdomain SHALL answer with a page saying the installation is not available, and its data SHALL be kept. If the business is suspended because its trial ended, the page SHALL say so and link to the page for requesting the licence link, and resuming SHALL be refused until a licence is activated or the trial is extended.

#### Scenario: Suspended business
- **WHEN** the operator suspends `baeren` and a waiter then opens the app
- **THEN** the app cannot log in and shows that the installation is not available, and after resuming, all data of `baeren` is still there

#### Scenario: Page after the end of the trial
- **WHEN** someone opens `https://baeren.<domain>/` after the trial of `baeren` has ended
- **THEN** the page says that the trial has ended and how to request a licence

#### Scenario: Resume after the end of the trial
- **WHEN** the operator resumes `baeren` although its trial has ended
- **THEN** the command fails, names the commands for licence and trial extension, and `baeren` stays suspended

## ADDED Requirements

### Requirement: Management commands do not overlap
Commands that change hosted businesses SHALL NOT run at the same time, whether the operator or the automatic provisioning starts them. A command SHALL wait for a running one for a limited time and then fail without changing anything.

#### Scenario: Update during provisioning
- **WHEN** the operator starts an update of all businesses while an installation is being created
- **THEN** the update starts after the creation has finished and both succeed

### Requirement: Backup of registration data
Registrations, licence requests and the plan of each business SHALL be part of the daily backup outside the hosted server and SHALL be restorable. Restoring a single business SHALL NOT change its plan or last day.

#### Scenario: Restore after licence activation
- **WHEN** `baeren` got a licence today and the operator restores its backup from last week
- **THEN** `baeren` shows the data of last week and is still licensed
