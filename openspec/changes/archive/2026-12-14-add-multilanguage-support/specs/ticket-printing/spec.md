# Spec Delta

## MODIFIED Requirements

### Requirement: Cancellation tickets
When a sent line is cancelled, including when its order is voided, the system SHALL print a ticket marked clearly as a cancellation on each printer the line was routed to when it was sent, following the same rules for inactive printers as sent orders. The mark SHALL be in the business language (spec localization). Changing a category's printers later SHALL NOT change where its sent lines are cancelled. If a printer the line was routed to was deleted, the STORNO ticket SHALL go to the printers its category is assigned to at the time of the cancellation instead. The ticket SHALL show the table, the order number, the quantity, the item, and the reason. Voiding an order SHALL create at most one cancellation ticket per printer.

#### Scenario: Cancel drink
- **WHEN** a sent "Beer" line is cancelled
- **THEN** the bar printer prints a STORNO ticket for "1 × Beer" with the table and reason

#### Scenario: Cancellation mark in French
- **WHEN** a sent "Bière" line is cancelled on an installation with business language `fr`
- **THEN** the bar printer prints a ticket marked "ANNULATION" for "1 × Bière" with the table and reason

#### Scenario: Cancel line printed on two printers
- **WHEN** a sent "Margherita" line that was printed on "Kitchen" and "Pass" is cancelled
- **THEN** both "Kitchen" and "Pass" print a STORNO ticket for it

#### Scenario: Assignment changed after sending
- **WHEN** a "Margherita" line was sent while "Pizza" was assigned to "Kitchen", "Pizza" is then moved to "Pass", and the line is cancelled
- **THEN** the STORNO ticket is printed on "Kitchen"

#### Scenario: Cancel a line that was not printed
- **WHEN** a sent line of a category that was assigned to no printer is cancelled
- **THEN** no STORNO ticket is created

#### Scenario: Printer of the line was deleted
- **WHEN** a "Beer" line was printed on "Bar", "Bar" was deleted, "Beer" is now assigned to "Bar 2", and the line is cancelled
- **THEN** "Bar 2" prints the STORNO ticket

### Requirement: Receipt content
A receipt SHALL contain the full invoice content in a layout for 80 mm paper: business details, invoice number and date, customer, lines with quantity, name, and amount, total, and the VAT breakdown and UID if the invoice has VAT. The receipt, including its copy and cancellation marks, SHALL be in the invoice language (spec localization). If the invoice was issued with a logo and with "Logo on receipts" on, the receipt SHALL start with the logo in black and white, centered and at most the printable width, above the business details. After printing, the paper SHALL be cut.

#### Scenario: Receipt with VAT
- **WHEN** the receipt of an invoice with VAT is printed
- **THEN** it shows the UID and the gross, net, and VAT amounts per rate below the total

#### Scenario: Receipt with logo
- **WHEN** an invoice is issued while a logo is set and "Logo on receipts" is on
- **THEN** its receipt prints the logo in black and white above the business name

#### Scenario: Receipt without logo by default
- **WHEN** an invoice is issued while a logo is set and "Logo on receipts" is off
- **THEN** its receipt prints no logo

#### Scenario: Copy keeps the logo choice
- **WHEN** an invoice was issued in German with "Logo on receipts" on, an admin then turns it off, and a staff member prints a copy
- **THEN** the copy prints the logo, marked "KOPIE"

#### Scenario: Copy keeps the invoice language
- **WHEN** an invoice was issued in Italian, the business language is then changed to English, and a staff member prints a copy
- **THEN** the copy is in Italian and marked "COPIA"
