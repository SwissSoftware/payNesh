# Spec Delta

## MODIFIED Requirements

### Requirement: Ticket content
Each production ticket SHALL show, in large readable text, the printer's ticket number, the table label, the waiter name, the date and time sent, the order number, and each line with quantity, item name, and note. After printing, the ticket SHALL be cut. Prices are not required on production tickets. A line or note longer than a large row on the printer's paper SHALL continue on the next rows, at spaces where possible, so no text is cut off.

#### Scenario: Ticket with note
- **WHEN** a line "1 × Margherita" with the note "extra spicy" is printed
- **THEN** the ticket shows the note directly below that line, together with the ticket number, table, waiter, time, and order number

#### Scenario: Long line on 58 mm paper
- **WHEN** a line "2 x Cordon bleu mit Pommes frites" with the note "ohne Zitrone bitte" is printed on a printer with 58 mm paper
- **THEN** the item name and the note each continue on further large rows of at most 16 characters, and every word of them is printed

### Requirement: Running ticket number per printer
Each ticket SHALL get the next number of its printer's counter when it is created, so numbers follow the printing order. Cancellation tickets SHALL use the same counter. The ticket number SHALL be shown with the printer's name, for example "BAR 0142". When the printer's name and number do not fit together on one large row of the printer's paper, the name SHALL print on its own large row or rows, and the 4-digit number on its own large row directly below, so neither is cut off.

#### Scenario: Consecutive numbers
- **WHEN** three drink tickets are created one after another
- **THEN** they carry three consecutive bar ticket numbers, and the kitchen counter is unchanged

#### Scenario: Cancellation numbered
- **WHEN** a drink line is cancelled after ticket "BAR 0142"
- **THEN** the STORNO ticket carries "BAR 0143"

#### Scenario: Short label stays on one row
- **WHEN** the printer "Bar" with 58 mm paper prints ticket 142
- **THEN** the ticket starts with the single large row "BAR 0142"

#### Scenario: Long printer name on 58 mm paper
- **WHEN** the printer "Kasse Terrasse" with 58 mm paper prints ticket or receipt 142
- **THEN** it starts with the large row "KASSE TERRASSE", followed by the large row "0142"

#### Scenario: Long printer name on 80 mm paper
- **WHEN** the printer "Kasse Terrasse" with 80 mm paper prints ticket 142
- **THEN** the ticket starts with the single large row "KASSE TERRASSE 0142", as before

#### Scenario: Moved ticket gets a new split label
- **WHEN** an open ticket labelled "KASSE TERRASSE" / "0142" on two rows is moved to the printer "Bar", which gets number 9
- **THEN** both label rows are replaced by the single row "BAR 0009", and the rest of the ticket is unchanged

#### Scenario: Ticket stored before the change is moved
- **WHEN** an open ticket stored with the single-row label "KITCHEN 0007" is moved to the printer "Kasse Terrasse" with 58 mm paper, which gets number 3
- **THEN** the label becomes "KASSE TERRASSE" / "0003", and the rest of the ticket is unchanged

### Requirement: ESC/POS ticket content
Tickets, receipts, and test prints on ESC/POS printers SHALL have the same content and layout as on Epson printers: normal and large (double width and height) rows, the logo as a black-and-white image, then a feed and a cut. Rows SHALL fit the printer's paper width: 48 characters on 80 mm paper, 32 on 58 mm. German, French, and Italian letters SHALL print correctly, the euro sign SHALL print as "EUR", and other characters SHALL print as "?".

#### Scenario: Large ticket number
- **WHEN** the kitchen ticket "KITCHEN 0142" is printed on an ESC/POS printer
- **THEN** the ticket number prints in double width and height, and the order lines in normal size

#### Scenario: Umlauts
- **WHEN** a line "1 × Rösti mit Spiegelei, Café crème" prints on an ESC/POS printer
- **THEN** "Rösti", "Café", and "crème" print with their accents

#### Scenario: Euro sign
- **WHEN** a line "Gutschein € 20" prints on an ESC/POS printer
- **THEN** it prints as "Gutschein EUR 20"

#### Scenario: 58 mm paper
- **WHEN** the printer "Counter" has paper width 58 mm and prints a receipt, a production ticket, a STORNO ticket, or a test print
- **THEN** no normal row is longer than 32 characters and no large row longer than 16, no text is cut off, and prices stay right-aligned

#### Scenario: Logo on an ESC/POS printer
- **WHEN** a logo is set, "Logo on receipts" is on, and a receipt prints on an ESC/POS printer
- **THEN** the logo prints centered, at most the printable width, before the receipt content

## ADDED Requirements

### Requirement: Receipt rows fit the paper
On a receipt, the invoice number SHALL be labelled, for example "Rechnungs-Nr. 2026-0001" in German, and SHALL never be split across rows. Item names that do not fit beside their amount SHALL continue on the next rows instead of being shortened. When the total label and amount do not fit on one large row, the amount SHALL print right-aligned on the next large row.

#### Scenario: Invoice number on 58 mm paper
- **WHEN** the German receipt of invoice "2026-0001" prints on a printer with 58 mm paper
- **THEN** it shows the large row "Rechnungs-Nr." followed by the large row "2026-0001"

#### Scenario: Invoice number on 80 mm paper
- **WHEN** the German receipt of invoice "2026-0001" prints on a printer with 80 mm paper
- **THEN** it shows the single large row "Rechnungs-Nr. 2026-0001"

#### Scenario: Long item name is not shortened
- **WHEN** a receipt line "1 x Gesichtsbehandlung Deluxe mit Massage" of 120.00 prints on 58 mm paper
- **THEN** the first row ends with the right-aligned amount "120.00", and the rest of the name continues on the next rows, indented, with every word printed

#### Scenario: Four-digit total on 58 mm paper
- **WHEN** a receipt with the total CHF 1234.50 prints on 58 mm paper
- **THEN** it shows the large row "Total CHF", followed by the large row "1234.50" right-aligned
