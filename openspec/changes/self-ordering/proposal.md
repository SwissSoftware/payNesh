# Proposal

## Why

Guests should be able to order and pay without waiting for staff: they scan a QR code on the table or order at a monitor in the shop, put their order together, pay with TWINT or card, and the kitchen and bar receive their tickets. A printed self-ordering ticket must always mean "paid", so staff never have to check payments; if something goes wrong, the guest comes to the staff with name and time.

## What Changes

- **With or without tables**: while the feature `tables` is on, every guest order belongs to a table, and the table always comes from the table's QR code. While `tables` is off (e.g. a small shop or a counter), guests order without a table, through a general QR code of the business or at an ordering monitor in the shop, and pick up their order at the counter.
- **Table QR codes** (only with `tables`): every table gets a random, non-guessable token. Admins can download one PDF with a QR code card per active table (table number, table name, business name, short instruction) and can regenerate the token of a single table, which invalidates its old QR code. The QR code opens the guest ordering page with the table preselected.
- **Counter ordering** (only without `tables`): admins can download one QR code card for the business and open the guest ordering page as an ordering monitor. The monitor starts a new, empty order after each order or after a period without input, so no guest sees the previous guest's name or order.
- **Guest ordering page** (public web page, no login): shows the active menu with images and prices, a cart with quantities and line notes, and a required guest name. With `tables`, the table comes from the token and cannot be changed by the guest.
- **Pay before print**: submitting the cart creates an order waiting for payment that is not printed and does not count anywhere. The guest is redirected to the payment provider (TWINT or card). Only when the provider confirms the captured payment does the order become sent and its tickets are printed through the existing category routing. Orders that are not paid within a time limit expire.
- **No rejection after payment**: item availability is checked when the cart is submitted. Once the payment is captured, the order is always accepted and printed, also if an item was deactivated in the meantime.
- **Availability check**: self-ordering only accepts orders while every active printer that receives a category in the cart is not offline, i.e. its print bridge has reported within the last 15 seconds (spec `print-bridge`, "Bridge printer status"); otherwise the guest sees "Self-ordering is currently not available, please order with the staff" and cannot pay.
- **Stock reservation**: with the feature `inventory` on, submitting the cart reserves the stock of tracked items; sold-out items cannot be added. The reservation becomes a normal stock reduction when the payment is captured and is released when the order expires. A captured order is never rejected for missing stock.
- **Guest language**: the guest ordering page starts in the browser language if it is supported, otherwise in the business language, and the guest can switch it. Tickets and staff screens stay in the business language.
- **Hosted only**: self-ordering can only be switched on for hosted installations.
- **Tickets**: self-ordering tickets show the guest name and a clear paid mark in the business language. "SELFORDER" stays the same word in every language; only "paid" is translated (de "SELFORDER BEZAHLT", en "SELFORDER PAID", fr "SELFORDER PAYÉ", it "SELFORDER PAGATO", es "SELFORDER PAGADO"). Without `tables`, the ticket shows that the order is picked up at the counter. The mark and the guest name wrap at the paper width and are never cut, also on 58 mm paper.
- **Confirmation page**: after payment the guest sees order number, name, time, table (with `tables`) or pickup at the counter (without `tables`), lines and amount.
- **Guest orders for staff**: guest orders appear in the existing order history with a guest mark and their payment and print status; the history filters get a guest-name filter next to the existing table, time and amount filters. Staff can reprint their tickets. Paid orders whose tickets were not printed within a few minutes are shown as a separate warning.
- **Online payment**: each installation uses its own merchant account; admins enter the provider credentials. Guests pay in the installation's currency; TWINT is offered only while the currency is CHF. Amounts on the guest ordering page use the order-screen format ("4.50 CHF"). The payment provider is behind a replaceable interface; Payrexx is the first provider. Payments are captured immediately. There is no automatic refund; refunds are done manually in the provider's dashboard. The installation owner pays no transaction fee to paynesh.
- **New feature `self-ordering`**, off by default, with or without `tables`. Applying a business template does not change it.
- **Privacy**: guest names are removed from guest orders after a retention period.

## Capabilities

### New Capabilities

- `self-ordering`: Guest ordering from a table QR code, a business QR code, or an ordering monitor: guest ordering page, required guest name, table or counter pickup depending on `tables`, ordering monitor reset, order waiting for payment and its expiry, availability check against the printers' print bridges, guest language, confirmation page, warning for paid but unprinted orders, retention of guest names.
- `online-payment`: Payment of guest orders with an external provider: provider configuration per installation, payment session in the installation's currency, TWINT only for CHF, verified and idempotent payment notifications, immediate capture, no automatic refund, provider-independent interface with Payrexx as first provider.

### Modified Capabilities

- `table-management`: Tables get a QR token that admins can regenerate, and admins can download a PDF with the QR codes of all active tables.
- `ticket-printing`: Ticket content for self-ordering orders (guest name, paid mark, counter pickup without tables), wrapped at the paper width.
- `order-taking`: Orders can come from guests as well as from staff, with or without a table; orders waiting for payment or expired do not appear in the order history; guest orders are marked in the history and can be filtered by guest name; a paid guest order is never rejected because of inactive items.
- `business-features`: New feature `self-ordering`, independent of `tables`, only on hosted installations, unchanged by business templates.
- `inventory`: Stock reservation for orders waiting for payment, released on expiry, never rejecting a captured order.
- `localization`: The guest ordering page follows the guest's language instead of the business language; new document mark for paid self-orders in all five languages.

## Impact

- **Depends on** `bridge-network-printers` (not created yet) only for network printers: the print bridge in the Android app must also print jobs of Epson ePOS and ESC/POS network printers in the event network and report their status, because hosted installations do not contact printer addresses. Installations whose printers are all "USB on a device" can use self-ordering without it, because USB printers already print on hosted installations through their bridge. Hosting itself is in place (`hosted-installations`, archived change `cloud-hosting`).
- **Builds on** `fit-prints-to-58mm-paper` (in progress) for wrapping ticket rows at the paper width.
- Backend: new order status for orders waiting for payment and expired orders, stock reservation on pending orders, order source (staff or guest), guest name and optional table on orders; `sentBy` no longer always a staff member; public, unauthenticated, rate-limited endpoints for menu, cart and order status; payment webhook endpoint; QR token on `DiningTable` and a business QR token for ordering without tables; QR PDF generation (new dependency for QR codes, e.g. ZXing); new `Feature.SELF_ORDERING`; new mark key in all 5 message bundles; Flyway migrations.
- App: guest ordering page (Flutter web, separate entry point) with ordering monitor mode, QR PDF download and token regeneration in table administration, business QR code download without tables, guest mark and guest-name filter in the order history, warning for paid but unprinted orders, payment provider settings for admins. The guest page and the staff screens follow the phone layout rules below 720 px.
- Reports and history: only sent orders count, as today; guest orders are marked as such.
- Trial and suspension (`add-registration-and-trial`): self-ordering is available in trials like every feature. A suspended installation already answers QR visitors with its "not available" page; orders waiting for payment expire.
- Open for the design: what happens when an admin sets a counted stock below the currently reserved quantity; how the ordering monitor handles card payment and TWINT on a shared screen; the expiry time of unpaid orders and the retention period of guest names.
- External: a Payrexx merchant account per installation (sandbox for development); provider webhooks must reach the backend.
- Docs: setup guide for self-ordering (provider account, credentials, printing the QR codes, setting up an ordering monitor).
