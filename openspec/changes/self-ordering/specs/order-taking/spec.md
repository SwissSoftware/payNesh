# Spec Delta

## MODIFIED Requirements

### Requirement: Void a sent order
An order SHALL be in exactly one state: `waiting for payment`, `expired`, `sent`, or `voided`. Admins, and stations with a staff PIN confirmation, SHALL be able to void a sent order, with a required reason. Voiding SHALL cancel all of its lines that are not cancelled yet and SHALL print cancellation tickets for them. Orders waiting for payment and expired orders SHALL NOT be voided.

#### Scenario: Admin voids an order
- **WHEN** an admin voids a sent order with 1 × "Beer" and 1 × "Margherita" with the reason "wrong table"
- **THEN** the order becomes `voided`, its total is 0.00, and the bar and kitchen printers each print a cancellation ticket

#### Scenario: Station voids an order with a PIN
- **WHEN** at the kitchen station, an active staff member voids a sent order with their PIN and the reason "double order"
- **THEN** the order becomes `voided`, cancellation tickets are printed, and the order records who voided it at which station

#### Scenario: Waiter cannot void
- **WHEN** a waiter tries to void an order from their own device
- **THEN** the system rejects the request as forbidden

#### Scenario: Unpaid guest order cannot be voided
- **WHEN** an admin tries to void a guest order that is waiting for payment
- **THEN** the system rejects the request and the order stays waiting for payment

## ADDED Requirements

### Requirement: Orders from guests
An order SHALL come either from a staff member or from a guest. A guest order SHALL be `waiting for payment` until it is paid or `expired`, and SHALL store the guest name, no staff member, and a table label only while `tables` was on when it was submitted. Its time sent SHALL be the time the payment was captured. A paid guest order SHALL NOT be rejected because of inactive or deleted items, tables, or categories.

#### Scenario: Guest order saved
- **WHEN** guest "Mia" at table "12" pays her order
- **THEN** the order is saved as a guest order with guest name "Mia", table label "12", no staff member, and the time of capture as time sent

#### Scenario: Guest order without table
- **WHEN** `tables` is off and guest "Tom" pays his order
- **THEN** the order is saved as a guest order without table label

#### Scenario: Staff orders unchanged
- **WHEN** a waiter sends an order
- **THEN** the order is saved as a staff order with the waiter, as before

### Requirement: Guest orders in the order history
The order history SHALL list only sent and voided orders. Guest orders SHALL appear in it with a guest mark and the guest name in place of the waiter name, with their print status, and staff SHALL be able to reprint their tickets. The history SHALL offer a guest-name filter next to its table, time and amount filters.

#### Scenario: Paid guest order listed
- **WHEN** guest "Mia" paid her order for table "12" and a waiter opens today's order history
- **THEN** the order is listed with a guest mark, "Mia", table "12", the time of capture, total, state and print status

#### Scenario: Unpaid and expired orders hidden
- **WHEN** one guest order waits for payment and another expired today
- **THEN** neither appears in today's order history

#### Scenario: Filter by guest name
- **WHEN** a staff member enters "mi" in the guest-name filter
- **THEN** only orders whose guest name contains "mi", ignoring case, are listed, for example "Mia" and "Emil"

#### Scenario: Reprint a guest ticket
- **WHEN** a waiter reprints the kitchen ticket of the guest order of "Mia"
- **THEN** the kitchen printer prints the ticket again, with the paid mark
