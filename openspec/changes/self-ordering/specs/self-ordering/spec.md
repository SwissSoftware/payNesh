# Spec Delta

## Purpose

Lets guests order and pay on their own, from a table QR code, a business QR code, or an ordering monitor in the shop, so that a printed self-ordering ticket always means the order is paid.

## ADDED Requirements

### Requirement: Guest ordering page
While `self-ordering` is on, a public guest ordering page SHALL be reachable without login. It SHALL show the active categories and active items with image, name and price, a cart with quantities and a note per line, the cart total, and a required guest name of 1 to 40 characters. Amounts SHALL use the order-screen format, for example "4.50 CHF". Inactive items and categories SHALL NOT be shown.

#### Scenario: Guest opens the page
- **WHEN** a guest opens the guest ordering page of a business with `self-ordering` on
- **THEN** the active menu with images and prices is shown, and no login is asked

#### Scenario: Guest name required
- **WHEN** a guest has 2 items in the cart and leaves the name empty
- **THEN** the guest cannot continue to payment, and the name field is marked

#### Scenario: Feature off
- **WHEN** someone opens the guest ordering page while `self-ordering` is off
- **THEN** the page shows "Self-ordering is currently not available, please order with the staff" and no menu

#### Scenario: Line note
- **WHEN** a guest adds "Margherita" with the note "no olives"
- **THEN** the cart shows the note below the line, and the note is sent with the order

### Requirement: Order from a table QR code
While `tables` and `self-ordering` are on, the guest ordering page SHALL only accept orders opened through the QR code of an active table. The table SHALL come from the table's QR token, SHALL be shown on the page, and SHALL NOT be changeable by the guest. An unknown, regenerated or deactivated table's token SHALL NOT allow ordering.

#### Scenario: Table preselected
- **WHEN** a guest scans the QR code of table "12" ("Terrace window")
- **THEN** the page shows table "12" "Terrace window", and the paid order is saved with table label "12"

#### Scenario: Old QR code after regeneration
- **WHEN** an admin regenerated the token of table "12" and a guest scans the old QR code
- **THEN** the page shows that this QR code is no longer valid and asks the guest to order with the staff

#### Scenario: Business QR code while tables are on
- **WHEN** `tables` is on and a guest opens the guest ordering page through the business QR code
- **THEN** the page asks the guest to scan the QR code on their table, and no order can be submitted

### Requirement: Order for pickup at the counter
While `tables` is off and `self-ordering` is on, guests SHALL order without a table through the business QR code or an ordering monitor. The page SHALL tell the guest that the order is picked up at the counter. Table QR codes SHALL NOT allow ordering while `tables` is off.

#### Scenario: Café without tables
- **WHEN** `tables` is off and a guest orders 2 × "Croissant" through the business QR code and pays
- **THEN** the order is saved without table label, and the confirmation says to pick it up at the counter

#### Scenario: Table QR code while tables are off
- **WHEN** `tables` is off and a guest scans an old table QR code
- **THEN** the page asks the guest to order with the staff, and no order can be submitted

### Requirement: Business QR code
While `tables` is off and `self-ordering` is on, an admin SHALL be able to download a PDF with one QR code card for the business, showing the QR code, the business name, and a short instruction in the business language saying that orders are picked up at the counter. The QR code SHALL contain a random business token.

#### Scenario: Download the counter card
- **WHEN** `tables` is off and an admin of café "Sonne" downloads the business QR code
- **THEN** the PDF shows a QR code that opens the guest ordering page of "Sonne", the name "Sonne", and the pickup instruction

#### Scenario: Tables on
- **WHEN** `tables` is on and an admin requests the business QR code
- **THEN** the system rejects the request, saying that guests order through the table QR codes

### Requirement: Ordering monitor
While `tables` is off, an admin SHALL be able to open the guest ordering page as an ordering monitor. After each order, and after 90 seconds without input, the monitor SHALL start a new, empty order with an empty guest name. On the monitor, the guest SHALL pay on their own phone: the monitor shows a QR code of the payment page and waits for the payment.

#### Scenario: Next guest sees nothing of the previous one
- **WHEN** guest "Mia" paid on the monitor and the confirmation was shown
- **THEN** after the confirmation the monitor shows an empty cart and an empty name field

#### Scenario: Guest walks away
- **WHEN** a guest put 3 items in the cart on the monitor and gives no input for 90 seconds
- **THEN** the monitor discards the cart and shows an empty order

#### Scenario: Pay on the phone
- **WHEN** a guest submits the cart on the monitor
- **THEN** the monitor shows a QR code; the guest scans it and pays on their phone, and the monitor shows the confirmation within 5 seconds of the captured payment

#### Scenario: Guest abandons payment on the monitor
- **WHEN** the monitor shows the payment QR code and nobody pays for 90 seconds
- **THEN** the monitor starts a new, empty order, and the unpaid order expires as any other

### Requirement: Order waiting for payment
Submitting the cart SHALL check availability and the items, save an order waiting for payment, and send the guest to the payment page. An order waiting for payment SHALL NOT be printed, SHALL NOT appear in the order history, reports or exports, and SHALL NOT count anywhere. Only a captured payment SHALL make the order sent and print its tickets through the category routing.

#### Scenario: Paid order is printed
- **WHEN** guest "Mia" at table "12" orders 1 × "Beer" and 1 × "Margherita" and the payment is captured
- **THEN** the order becomes sent with the time of capture, and the bar and kitchen printers print their tickets

#### Scenario: Unpaid order is not printed
- **WHEN** a guest submits the cart and closes the payment page without paying
- **THEN** nothing is printed, and the order does not appear in the order history

#### Scenario: Inactive item at submit
- **WHEN** a guest submits a cart with "Tiramisu" after an admin deactivated it
- **THEN** the submit is rejected, the guest sees that "Tiramisu" is no longer available, and the cart stays so the guest can remove it

#### Scenario: Same submit twice
- **WHEN** the same submit request reaches the system twice
- **THEN** only one order waiting for payment is saved

### Requirement: Unpaid orders expire
An order waiting for payment SHALL expire 15 minutes after it was submitted if no captured payment was confirmed. An expired order SHALL NOT be printed or counted, and SHALL NOT appear in the order history. A captured payment confirmed for an expired order SHALL still make it sent and print it.

#### Scenario: Guest never pays
- **WHEN** a guest submitted the cart 16 minutes ago and did not pay
- **THEN** the order is expired, and nothing was printed

#### Scenario: Late capture
- **WHEN** the provider confirms a captured payment 1 minute after the order expired
- **THEN** the order becomes sent and its tickets are printed

### Requirement: No rejection after payment
Once a payment is captured, the order SHALL always become sent and be printed, also if an item, category or table was deactivated or deleted in the meantime, `self-ordering` was switched off, or a tracked item has less stock than ordered.

#### Scenario: Item deactivated during payment
- **WHEN** a guest pays for "Tiramisu" and an admin deactivated "Tiramisu" while the guest was paying
- **THEN** the order becomes sent with "Tiramisu" and the kitchen ticket is printed

### Requirement: Self-ordering availability
Submitting a cart SHALL be rejected while any active printer that receives a category in the cart is offline, or while no payment provider is configured. The guest SHALL see "Self-ordering is currently not available, please order with the staff" and SHALL NOT reach payment. Items of categories that are not printed SHALL NOT need a printer.

#### Scenario: Print bridge not running
- **WHEN** the kitchen printer's bridge has not reported for 20 seconds and a guest submits a cart with "Margherita" routed to the kitchen
- **THEN** the guest sees "Self-ordering is currently not available, please order with the staff", and no order is saved

#### Scenario: Only the bar is needed
- **WHEN** the kitchen printer is offline, the bar printer is ready, and a guest submits a cart with only drinks routed to the bar
- **THEN** the order is accepted and the guest is sent to payment

#### Scenario: No provider configured
- **WHEN** `self-ordering` is on but no payment provider credentials are saved
- **THEN** guests cannot submit a cart and see the not-available message

### Requirement: Guest language
The guest ordering page SHALL start in the browser language if it is supported, otherwise in the business language, and the guest SHALL be able to switch to any supported language. The chosen language SHALL NOT change tickets, staff screens, or the business language. Menu items and categories SHALL appear as entered.

#### Scenario: English tourist in a German business
- **WHEN** a guest with an English browser opens the page of a business with language `de`
- **THEN** the page is in English, and the kitchen ticket of the order is in German

#### Scenario: Unsupported browser language
- **WHEN** a guest with a Portuguese browser opens the page of a business with language `fr`
- **THEN** the page is in French

### Requirement: Confirmation page
After a captured payment, the guest SHALL see a confirmation with order number, guest name, time, the table (with `tables`) or pickup at the counter (without `tables`), the lines, and the amount paid. If the payment failed or was cancelled, the guest SHALL return to the cart with its lines kept and SHALL be able to pay again.

#### Scenario: Confirmation at a table
- **WHEN** guest "Mia" at table "12" paid 12.50 CHF for her order
- **THEN** the confirmation shows the order number, "Mia", the time, table "12", the lines and "12.50 CHF"

#### Scenario: Payment cancelled
- **WHEN** a guest cancels on the payment page
- **THEN** the guest returns to the cart with the same lines and name, and can submit again

### Requirement: Paid but unprinted warning
Staff SHALL see a warning listing paid guest orders whose tickets were not all printed 5 minutes after the payment was captured, with guest name, table or counter, time and print status, until the tickets are printed, discarded or the order is voided.

#### Scenario: Kitchen printer out of paper
- **WHEN** the payment of guest "Mia" was captured 6 minutes ago and her kitchen ticket waits for paper
- **THEN** the order history shows a warning with "Mia", her table, the time and "paper end"

### Requirement: Guest name retention
Guest names SHALL be removed from guest orders 90 days after the order was sent or expired. Afterwards the order SHALL show "Guest" instead of a name; all other order data SHALL stay.

#### Scenario: Old guest order
- **WHEN** a guest order of "Mia" was sent 91 days ago
- **THEN** the order history shows the order as from "Guest", with unchanged lines and total

### Requirement: Public endpoints are limited
The unauthenticated guest endpoints SHALL answer only the active menu, cart submission, order status of the guest's own order, and availability, and SHALL be rate-limited per network address. They SHALL NOT reveal staff, other orders, customers or settings other than business name, logo, language, currency and `tables`.

#### Scenario: Too many submits
- **WHEN** one network address submits more than 30 carts within 15 minutes
- **THEN** further submits from that address are rejected for 15 minutes

#### Scenario: Guessing order numbers
- **WHEN** someone asks for the status of an order with only its order number
- **THEN** the system answers nothing; the status is only available with the order's random guest key
