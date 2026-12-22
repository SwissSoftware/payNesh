# Spec Delta

## ADDED Requirements

### Requirement: Table QR token
Every table SHALL have a random QR token that cannot be guessed from the table number, the name, or other tables' tokens. A new table SHALL get a token when it is created. Changing a table's number or name, or deactivating and reactivating it, SHALL keep its token. Deleting a table SHALL make its token invalid.

#### Scenario: New table
- **WHEN** an admin creates table "12"
- **THEN** table "12" has a QR token, different from every other table's token

#### Scenario: Renumbering keeps the QR code
- **WHEN** an admin changes the number of table "12" to "14"
- **THEN** the printed QR code of the table still opens the guest ordering page, now with table "14"

#### Scenario: Existing tables after the update
- **WHEN** an installation with 20 tables is updated to the version with self-ordering
- **THEN** each of the 20 tables has its own QR token

### Requirement: Regenerate a table's QR code
While `self-ordering` is on, an admin SHALL be able to regenerate the QR token of a single table after a confirmation. The old QR code SHALL stop allowing orders at once. Orders already waiting for payment SHALL keep their table.

#### Scenario: Stolen QR card
- **WHEN** an admin regenerates the QR code of table "12" and confirms
- **THEN** the old QR code of table "12" no longer allows ordering, and the new QR code does

#### Scenario: Waiter cannot regenerate
- **WHEN** a waiter tries to regenerate the QR code of a table
- **THEN** the system rejects the request with 403 Forbidden and nothing changes

### Requirement: Table QR codes PDF
While `tables` and `self-ordering` are on, an admin SHALL be able to download one PDF with one QR code card per active table, sorted like the waiter table list. Each card SHALL show the QR code, the table number, the table name if set, the business name, and a short instruction in the business language. Inactive tables SHALL NOT be included.

#### Scenario: Print table cards
- **WHEN** active tables "2" and "10" ("Window") and inactive table "3" exist and an admin downloads the QR codes PDF
- **THEN** the PDF has a card for "2" and a card for "10" "Window", each with the business name, the instruction and a QR code that opens the guest ordering page for that table, and no card for "3"

#### Scenario: Self-ordering off
- **WHEN** `self-ordering` is off and an admin requests the QR codes PDF
- **THEN** the system rejects the request, saying that self-ordering is off
