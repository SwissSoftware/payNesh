# Spec Delta

## ADDED Requirements

### Requirement: Guest orders reserve stock
While `inventory` is on, submitting a guest cart SHALL reserve the ordered quantity of every tracked item. The submit SHALL be rejected, naming each short item with its available quantity, if any tracked item has less available stock than ordered. Available stock SHALL be the stock minus all reserved quantities. A reservation SHALL NOT change the stock or write a journal entry.

#### Scenario: Reserve on submit
- **WHEN** "Cola" has a stock of 10 and a guest submits a cart with 3 "Cola"
- **THEN** 3 "Cola" are reserved, the stock stays 10, and the available stock is 7

#### Scenario: Last pieces reserved by a guest
- **WHEN** "Tiramisu" has a stock of 1 and is reserved by an unpaid guest order
- **THEN** a waiter's order with 1 "Tiramisu" is rejected with 0 left, and a second guest cannot add "Tiramisu" to the cart

### Requirement: Reserved stock is not available
While `inventory` is on, staff orders, the sold-out mark on the order screen, and the guest ordering page SHALL use the available stock instead of the stock. Guests SHALL NOT be able to add tracked items with available stock 0, which are shown as sold out.

#### Scenario: Sold out on the guest page
- **WHEN** "Tiramisu" has a stock of 2 and 2 are reserved
- **THEN** the guest ordering page and the order screen show "Tiramisu" as sold out

### Requirement: Payment turns the reservation into a sale
When the payment of a guest order is captured, its reservation SHALL be removed and the stock of each tracked item SHALL be reduced by the ordered quantity, recorded in the journal as a sale with the order and without staff member. The order SHALL never be rejected for missing stock: if the stock is lower than the ordered quantity, it SHALL be reduced to 0, and the journal SHALL record the actual change with a note.

#### Scenario: Paid guest order
- **WHEN** "Cola" has a stock of 10 with 3 reserved by the order of "Mia", and her payment is captured
- **THEN** the stock is 7, nothing is reserved, and the journal shows a sale of -3 with her order

#### Scenario: Stock counted lower during payment
- **WHEN** 3 "Cola" are reserved by an unpaid guest order, an admin counts the stock as 1, and then the payment is captured
- **THEN** the order is sent, the stock is 0, and the journal shows a sale of -1 with a note that 3 were ordered

#### Scenario: Item no longer tracked
- **WHEN** an admin stops tracking "Cola" while 3 are reserved, and then the payment is captured
- **THEN** the order is sent, and no stock changes

### Requirement: Expiry releases the reservation
When a guest order expires, its reservation SHALL be removed, so the pieces are available again. The stock SHALL NOT change and no journal entry SHALL be written.

#### Scenario: Guest does not pay
- **WHEN** 3 "Cola" are reserved by a guest order and the order expires
- **THEN** the available stock of "Cola" is 3 higher again, and the stock is unchanged

### Requirement: Counting below the reserved quantity
An admin SHALL be able to count a stock lower than the quantity currently reserved. The available stock SHALL then be 0 and the item SHALL be shown as sold out until more stock is recorded or the reservations end. The inventory screen SHALL show the reserved quantity of each tracked item.

#### Scenario: Count with reservations
- **WHEN** 3 "Cola" are reserved and an admin counts the stock of "Cola" as 1
- **THEN** the count is saved with stock 1, "Cola" is sold out, and the inventory screen shows 3 reserved
