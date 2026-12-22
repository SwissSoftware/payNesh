# Spec Delta

## ADDED Requirements

### Requirement: Self-ordering ticket content
A production ticket of a guest order SHALL show, instead of the waiter name, the guest name and the paid mark of the business language, both in large text. Without a table, it SHALL show the counter pickup mark instead of a table label. All other ticket content SHALL be as for staff orders. Cancellation tickets of guest orders SHALL show the guest name.

#### Scenario: Guest order at a table
- **WHEN** guest "Mia" at table "12" pays an order with 1 × "Margherita" on an installation with language `de`
- **THEN** the kitchen ticket shows "SELFORDER BEZAHLT", "Mia", table "12", the time, the order number, and "1 × Margherita", and no waiter name

#### Scenario: Guest order at the counter
- **WHEN** `tables` is off and guest "Tom" pays an order on an installation with language `en`
- **THEN** the ticket shows "SELFORDER PAID", "Tom" and "PICKUP AT COUNTER", and no table label

#### Scenario: Staff order unchanged
- **WHEN** a waiter sends an order for table "12"
- **THEN** the ticket has no paid mark and shows the waiter name as before

#### Scenario: Reprint keeps the mark
- **WHEN** staff reprint the kitchen ticket of the paid guest order of "Mia"
- **THEN** the reprinted ticket shows "SELFORDER BEZAHLT" and "Mia" as the original

### Requirement: Self-ordering marks fit the paper
The paid mark, the counter pickup mark and the guest name SHALL wrap at the printer's paper width and SHALL never be cut or shortened, on 80 mm and on 58 mm paper.

#### Scenario: Long guest name on 58 mm paper
- **WHEN** guest "Maximiliane von Hohenberg-Rothenfels" orders and the kitchen printer has 58 mm paper
- **THEN** the guest name is printed over as many rows as needed, with every character printed

#### Scenario: Long mark on 58 mm paper
- **WHEN** the business language is `es` and the bar printer has 58 mm paper
- **THEN** "SELFORDER PAGADO" and "RECOGER EN EL MOSTRADOR" are printed in full, wrapped between words
