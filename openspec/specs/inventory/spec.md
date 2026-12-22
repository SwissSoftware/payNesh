# inventory Specification

## Purpose
Optional stock keeping for menu items: admins track how many pieces of selected items are left, sales reduce the stock and are blocked when it runs out, and every stock change is recorded, warned about when low, and exportable.

## Requirements

### Requirement: Inventory is optional
All inventory functions SHALL be available only while the feature `inventory` is on. While it is off, no stock SHALL be checked or reduced, the inventory functions SHALL be hidden, and their requests SHALL be rejected with a message that inventory is switched off. Stock values, minimum stocks, and the journal SHALL be kept.

#### Scenario: Ordering with inventory off
- **WHEN** `inventory` is off and "Cola" was tracked with a stock of 3, and a waiter sends an order with 5 "Cola"
- **THEN** the order is sent, and the stock of "Cola" stays 3

#### Scenario: Inventory request with inventory off
- **WHEN** a request to record a goods receipt reaches an installation with `inventory` off
- **THEN** the system rejects it with a message that inventory is switched off

#### Scenario: Inventory on again
- **WHEN** an admin switches `inventory` off and later on again
- **THEN** every item shows the same tracking, stock, and minimum stock as before, and the journal is complete

### Requirement: Stock tracking per item
While `inventory` is on, admins SHALL be able to turn stock tracking on and off for each menu item. Turning it on SHALL require a starting stock. Untracked items SHALL be unlimited. Turning tracking off SHALL keep the journal; turning it on again SHALL require a new starting stock.

#### Scenario: Track a drink
- **WHEN** an admin turns on tracking for "Cola" with a starting stock of 24
- **THEN** "Cola" has a stock of 24, and the journal shows a "start of tracking" entry with +24 and the resulting stock 24

#### Scenario: Service stays unlimited
- **WHEN** "Haircut" is not tracked and a waiter sends an order with 3 "Haircut"
- **THEN** the order is sent without any stock check for "Haircut"

#### Scenario: Tracking on without starting stock
- **WHEN** an admin turns on tracking for "Cola" without a starting stock
- **THEN** the system rejects it with a validation error

#### Scenario: Tracking off
- **WHEN** an admin turns off tracking for "Cola" with a stock of 10
- **THEN** "Cola" is unlimited again, no stock is shown for it, and its journal entries stay

### Requirement: Stock values
A stock SHALL be a whole number of pieces from 0 to 99 999. A minimum stock SHALL be optional and, if set, a whole number from 0 to 99 999. Any other value SHALL be rejected with a validation error.

#### Scenario: Invalid stock rejected
- **WHEN** an admin saves a stock of -1, 2.5, or 100 000
- **THEN** the system rejects it with a validation error, and the stock stays unchanged

#### Scenario: Minimum stock optional
- **WHEN** an admin tracks "Cola" without a minimum stock
- **THEN** "Cola" is tracked and never marked "low"

### Requirement: Sending an order reduces stock
While `inventory` is on, sending an order SHALL reduce the stock of every tracked item by the total quantity of that item over all lines of the order, in the same step as the order is saved. Each reduction SHALL be recorded in the journal with the order.

#### Scenario: Sale reduces stock
- **WHEN** "Cola" has a stock of 24 and a waiter sends an order with two lines of 2 and 3 "Cola"
- **THEN** the stock of "Cola" is 19, and the journal shows a sale of -5 with that order

#### Scenario: Order without tracked items
- **WHEN** a waiter sends an order that only contains untracked items
- **THEN** no stock changes and no journal entry is written

### Requirement: Not enough stock rejects the order
While `inventory` is on, an order SHALL be rejected as a whole if any tracked item has less stock than its total quantity in the order. The rejection SHALL name each such item with its remaining stock, and SHALL change no stock and save no order. Two orders sent at the same time SHALL NOT together sell more than the stock.

#### Scenario: Last pieces
- **WHEN** "Cola" has a stock of 2 and a waiter sends an order with 3 "Cola" and 1 "Margherita"
- **THEN** the order is rejected with a message that only 2 "Cola" are left, no order is saved, and the stock of "Cola" stays 2

#### Scenario: Several items short
- **WHEN** "Cola" has 1 left and "Tiramisu" has 0 left, and an order contains 2 of each
- **THEN** the rejection names "Cola" with 1 and "Tiramisu" with 0

#### Scenario: Two waiters, one piece
- **WHEN** "Tiramisu" has a stock of 1 and two waiters each send an order with 1 "Tiramisu" at the same time
- **THEN** exactly one order is sent, the other is rejected with the remaining stock 0, and the stock is 0

#### Scenario: Waiter adjusts the order
- **WHEN** an order was rejected because only 2 "Cola" are left
- **THEN** the order being built stays on the device, the affected lines are marked, and the waiter can reduce the quantity and send again

### Requirement: Sold-out items in the order screen
While `inventory` is on, the order screen SHALL mark tracked items with stock 0 as "sold out" and SHALL NOT let staff add them. The mark SHALL be updated whenever the menu is refreshed. Tiles of items with stock above 0 SHALL look as before and SHALL NOT show the stock.

#### Scenario: Sold-out tile
- **WHEN** "Tiramisu" is tracked with stock 0 and a waiter opens the order screen
- **THEN** the "Tiramisu" tile is shown greyed out with "Sold out", and tapping it adds no line

#### Scenario: Back in stock
- **WHEN** an admin records a goods receipt of 6 "Tiramisu" and the waiter's menu is refreshed
- **THEN** the "Tiramisu" tile is shown normally and can be added again

### Requirement: Cancelling restocks
Cancelling a line, and voiding an order, SHALL add the cancelled quantity back to the item's stock and record it in the journal, but only for lines whose sending reduced stock and only while the item is tracked. Lines sent while `inventory` was off or the item was untracked SHALL NOT change the stock.

#### Scenario: Cancel a line
- **WHEN** a line with 3 "Cola" reduced the stock from 10 to 7, and an admin cancels that line
- **THEN** the stock of "Cola" is 10, and the journal shows a cancellation of +3 with the order

#### Scenario: Void an order
- **WHEN** an order with 2 "Cola" and 1 "Tiramisu", both tracked, is voided
- **THEN** 2 "Cola" and 1 "Tiramisu" are added back, each with a journal entry

#### Scenario: Line sent before tracking
- **WHEN** a line with 2 "Cola" was sent before tracking was turned on for "Cola", and the line is cancelled
- **THEN** the stock of "Cola" does not change

#### Scenario: Cancel while inventory is off
- **WHEN** a line that reduced stock is cancelled while `inventory` is off
- **THEN** the stock does not change and no journal entry is written

### Requirement: Goods receipt
Admins SHALL be able to record a goods receipt for a tracked item: a number of pieces from 1 to 99 999 that is added to the stock, with an optional note of at most 140 characters. The resulting stock SHALL NOT exceed 99 999.

#### Scenario: Delivery arrives
- **WHEN** "Cola" has a stock of 4 and an admin records a goods receipt of 24 with the note "Delivery Feldschlösschen"
- **THEN** the stock is 28, and the journal shows a receipt of +24 with the note

#### Scenario: Receipt on an untracked item
- **WHEN** an admin records a goods receipt for "Haircut", which is not tracked
- **THEN** the system rejects it with a validation error

### Requirement: Stock count
Admins SHALL be able to set the stock of a tracked item to a counted value with a required reason of 1 to 140 characters, for example after a stocktaking, breakage, or own consumption. The journal SHALL record the difference to the previous stock.

#### Scenario: Breakage
- **WHEN** "Cola" has a stock of 28 and an admin sets it to 26 with the reason "2 bottles broken"
- **THEN** the stock is 26, and the journal shows a count of -2 with the reason

#### Scenario: Count without reason
- **WHEN** an admin sets a counted stock without a reason
- **THEN** the system rejects it with a validation error, and the stock stays unchanged

### Requirement: Movement journal
Every stock change SHALL be recorded as a journal entry with the time, item name, kind (start of tracking, receipt, count, sale, cancellation), change in pieces, resulting stock, the person who caused it, and the note, reason, or order. Entries SHALL NOT be changed or deleted, also not when the item is renamed or deleted. Admins SHALL be able to view the journal for a period, for all items or one item, newest first.

#### Scenario: Journal of one item
- **WHEN** an admin opens the journal of "Cola" for this month
- **THEN** all changes of "Cola" in this month are listed newest first with kind, change, resulting stock, person, and note or order

#### Scenario: Renamed item
- **WHEN** "Cola" is renamed to "Coca-Cola" after sales were recorded
- **THEN** earlier journal entries keep the name "Cola"

#### Scenario: Deleted item
- **WHEN** an admin deletes an item that was never ordered but had a goods receipt
- **THEN** the item is deleted, and its journal entries stay with its name

### Requirement: Minimum stock warning
A tracked item with a minimum stock SHALL be marked "low" while its stock is at or below the minimum stock. The inventory screen SHALL show the number of low items and SHALL offer a filter that shows only them.

#### Scenario: Stock reaches the minimum
- **WHEN** "Cola" has a minimum stock of 6 and a sale reduces its stock from 8 to 6
- **THEN** "Cola" is marked "low" in the inventory screen

#### Scenario: Filter low items
- **WHEN** "Cola" and "Tiramisu" are low and "Fanta" is not, and an admin chooses the filter "Low stock"
- **THEN** only "Cola" and "Tiramisu" are listed

#### Scenario: Receipt clears the warning
- **WHEN** "Cola" is low with stock 6 and minimum 6, and a goods receipt of 24 is recorded
- **THEN** "Cola" is no longer marked "low"

### Requirement: Inventory screen
While `inventory` is on, admins SHALL have an inventory screen that lists all items by category with tracking, stock, minimum stock, and the "low" mark, and offers turning tracking on and off, goods receipt, stock count, and the journal. On screens narrower than 720 px, all of this SHALL be reachable without content cut off. Waiters and stations SHALL NOT have this screen.

#### Scenario: Open the inventory
- **WHEN** an admin opens the inventory screen
- **THEN** all items are listed by category, tracked items with their stock and minimum stock, untracked items as "not tracked"

#### Scenario: Inventory on a phone
- **WHEN** an admin opens the inventory on a phone 360 px wide and records a goods receipt for "Cola"
- **THEN** the list, the receipt dialog, and its buttons are fully visible, and the receipt is saved

#### Scenario: Waiter has no inventory
- **WHEN** a waiter calls an inventory function
- **THEN** the system rejects the request as forbidden, and the waiter app shows no inventory entry

### Requirement: Inventory Excel export
Admins SHALL be able to export the inventory as an `.xlsx` file with two sheets: the stock list (category, item, stock, minimum stock, low) of all tracked items as of the export, and the journal entries of a chosen period of at most 366 days, default the current month. Numbers SHALL be stored as numbers and times in the business's local time.

#### Scenario: Export this month
- **WHEN** an admin exports the inventory for December 2026
- **THEN** the file contains the current stock of every tracked item and every journal entry from 1 to 31 December 2026

#### Scenario: Period too long
- **WHEN** an admin exports the inventory for a period of 400 days
- **THEN** the system rejects it with a validation error
