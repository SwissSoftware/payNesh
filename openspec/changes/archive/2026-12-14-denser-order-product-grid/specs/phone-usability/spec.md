## MODIFIED Requirements

### Requirement: Key order information emphasised on phones
On phones, the item name on a menu tile, the order total and the table number SHALL be shown at least 16 logical pixels high, so the waiter can read them at arm's length. This SHALL also apply to the table number in the compact table chip of the collapsed order bar.

#### Scenario: Total and table readable
- **WHEN** a waiter on a phone has an order for table "12" with a total of 38.00 CHF and the lines are expanded
- **THEN** "Table 12" and "38.00 CHF" are each shown at 16 pixels or larger

#### Scenario: Table chip readable
- **WHEN** a waiter on a phone has an order for table "12" and the lines are collapsed
- **THEN** "12" in the table chip and the total are each shown at 16 pixels or larger, and the chip is at least 48 pixels high

#### Scenario: Long item name fits the tile
- **WHEN** a menu tile without image shows "Spaghetti Carbonara grande" on a 360-pixel phone
- **THEN** the name is shown on up to two lines at 16 pixels or larger, the price stays visible, and nothing overflows the tile

#### Scenario: Collapsed bar fits a narrow phone
- **WHEN** a waiter on a 360-pixel phone with `tables` and `customers` on has table "TERRACE10", a customer, 12 items, and a total of 1234.50 CHF, and the lines are collapsed
- **THEN** the table chip, customer button, total, and expand control are all visible, the item count may be shortened, and nothing overflows horizontally
