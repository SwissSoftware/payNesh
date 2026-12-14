## MODIFIED Requirements

### Requirement: Chosen table always visible
While `tables` is on, the order screen SHALL always show the chosen table number, or a prompt to choose one. Wide screens, and phones with expanded lines, SHALL show a single line with the number, and the name and group if set. Phones with a collapsed order SHALL show a compact chip with the number in the order bar. Group tabs, favorite star, entry field, and table list SHALL be shown only in the table picker, opened by tapping the line or chip.

#### Scenario: More room for products
- **WHEN** a table is chosen and the picker is closed
- **THEN** the order screen shows only the table line or table chip for the table, and no table list or group tabs

#### Scenario: After sending
- **WHEN** an order for table "3" was sent
- **THEN** the table line or chip asks to choose a table and the picker stays closed

#### Scenario: Compact table chip on a phone
- **WHEN** a waiter on a phone has chosen table "12" ("Terrace window", group "Row 2") and the order is collapsed
- **THEN** the order bar shows a chip with "12", no full-width table line is shown, and tapping the chip opens the table picker

#### Scenario: No table yet on a phone
- **WHEN** a waiter on a phone has not chosen a table and the order is collapsed
- **THEN** the order bar shows a chip that asks to choose a table, and tapping it opens the table picker

#### Scenario: Table missing on send on a phone
- **WHEN** a waiter on a phone sends a collapsed order without a table
- **THEN** the chip shows that a table is missing in the error colour, and the picker opens

#### Scenario: Full table line when expanded
- **WHEN** a waiter on a phone with table "12" expands the order lines
- **THEN** the full table line with "Table 12 · Terrace window · Row 2" is shown above the lines

### Requirement: Collapsible order on phones
Below 720 pixels, the order SHALL be collapsible. Collapsed, it SHALL show one bar with the table chip (`tables` on), a customer button (`customers` on), item count, total, and the send button; expanded, also the table line, customer field, and lines. One tap SHALL expand or collapse it. It SHALL start collapsed, adding an item SHALL NOT expand it, and the state SHALL stay across tables and sections. Wider screens SHALL always show lines, table line, and customer field.

#### Scenario: More products visible
- **WHEN** a waiter on a phone has an order with 6 lines and the lines are collapsed
- **THEN** no order lines, no full-width table line, and no customer field are shown, the bar shows "6" items and the total, and the menu takes the rest of the screen

#### Scenario: Expand and collapse
- **WHEN** the waiter taps the collapsed order bar
- **THEN** the table line, the customer field if customers are on, and the lines are shown and can be changed, and tapping collapse hides them again

#### Scenario: Adding keeps it collapsed
- **WHEN** the lines are collapsed and the waiter taps the "Cola" tile
- **THEN** the item count and total update and the lines stay collapsed

#### Scenario: Send while collapsed
- **WHEN** the lines are collapsed and the waiter taps the send button
- **THEN** the order is sent as when the lines are shown

#### Scenario: Tablet keeps the lines
- **WHEN** the screen is 1280 pixels wide
- **THEN** the table line, the customer field if customers are on, and the order lines are always shown next to the menu, without a collapse control

#### Scenario: Pick a customer from the collapsed bar
- **WHEN** `customers` is on, a staff member on a phone has the order collapsed, and taps the customer button
- **THEN** the customer picker opens, and after picking "Laura Meier" the order has that customer and stays collapsed

#### Scenario: Customer chosen shown on the button
- **WHEN** the order has the customer "Laura Meier" and is collapsed on a phone
- **THEN** the customer button is shown as filled, and its label for screen readers and its tooltip name "Laura Meier"

#### Scenario: Required customer missing
- **WHEN** `tables` is off, `customers` is on, and a staff member on a phone confirms a collapsed order without a customer
- **THEN** nothing is sent, the customer button is shown in the error colour, and the message says a customer is required

## ADDED Requirements

### Requirement: Amount before currency on the order screen
On the order screen, every amount SHALL be shown as the amount with two decimals, followed by a space and the configured currency code, for example "4.50 CHF". This SHALL apply to the prices on compact menu tiles and to the order total. Other screens SHALL keep their current format.

#### Scenario: Tile price
- **WHEN** "Fanta" without image costs 4.50 and the currency is CHF
- **THEN** its tile on the order screen shows "4.50 CHF"

#### Scenario: Order total
- **WHEN** the order has 2 × 4.50 and 1 × 18.00
- **THEN** the order screen shows the total "27.00 CHF"

#### Scenario: Other currency
- **WHEN** the configured currency is EUR and the total is 12.00
- **THEN** the order screen shows "12.00 EUR"

#### Scenario: Order history unchanged
- **WHEN** the waiter opens the order history for an order of 27.00
- **THEN** the history shows the total as before this change
