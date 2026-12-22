# Tasks

## 1. Schema and feature

- [x] 1.1 Add `V28__self_ordering.sql` (design D1, D3, D5, D8, D11): `feature_self_ordering`, order lifecycle columns/constraints (`source`, `guest_name`, `created_at`, `guest_key`, `expires_at`, nullable `sent_by`/`sent_at`, status values), `payment`, `stock_reservation`, nullable `stock_movement.staff_id`, `dining_table.qr_token` and `installation_settings.guest_token` with backfill, provider settings columns; verify with a Flyway migration test on a database with existing orders, tables and stock movements (all keep their values, every table has a distinct token)
- [x] 1.2 Add `Feature.SELF_ORDERING`, the `pos.hosted` property (`POS_HOSTED`), the hosted-only validation and `selfOrderingAvailable` in `/settings`; leave it untouched by templates; verify with settings tests for "On-site installation", "Hosted café without tables", "Template keeps self-ordering" and "Self-ordering off after the update"
- [x] 1.3 Extend `OrderStatus`/`Order` with `PENDING_PAYMENT`, `EXPIRED`, source and guest name; filter history, reports, exports, station lists and invoices to `sent`/`voided`; reject voiding of non-sent orders; verify with order tests "Unpaid and expired orders hidden", "Unpaid guest order cannot be voided", and the existing order/report/export tests staying green

## 2. Inventory reservations

- [x] 2.1 Implement available stock (stock − reserved) in `InventoryService.reserve`, `soldOutIds` and the menu responses, and reservation rows under the existing item row locks (design D5); verify with tests "Reserve on submit", "Last pieces reserved by a guest" and "Sold out on the guest page", including a concurrent staff send vs. guest submit
- [x] 2.2 Implement reservation → sale on capture (clamped at 0 with note, `staff_id` null), release on expiry, and count below reserved; show the reserved quantity on the inventory screen; verify with tests "Paid guest order", "Stock counted lower during payment", "Item no longer tracked", "Guest does not pay", "Count with reservations", and a Flutter widget test for the reserved column

## 3. Payment provider

- [x] 3.1 Add the `PaymentProvider` interface, `payment` repository and `PayrexxProvider` (Gateway create/retrieve, `ApiSignature`, `validity` 15 min, TWINT only for CHF) (design D3); verify with unit tests against a stubbed HTTP server for signature, request body (amount, currency, `pm`, redirect URLs, `referenceId`) and status mapping
- [x] 3.2 Add the admin payment provider settings endpoints (save, write-only secret, `secretSaved`, test credentials, admin only); verify with tests "Save credentials", "Test credentials", "Waiter cannot read credentials" and "Only Payrexx selectable"
- [x] 3.3 Add the payment provider settings to the admin app settings screen (instance, secret, test button, phone layout below 720 px); verify with a Flutter widget test that the secret field is never prefilled and "secret saved" is shown

## 4. Guest ordering backend

- [x] 4.1 Open `/guest/**` and `/payments/webhook/**` in `SecurityConfig`, and add `GuestAddressLimit` (30 submits / 300 reads per 15 min per address) (design D7); verify with security tests that staff endpoints stay closed for guests and with "Too many submits"
- [x] 4.2 Add `GET /guest/entry/{token}` and `GET /guest/menu` (business name, logo, language, currency, `tables`, table or counter, availability, active menu with sold-out flags; nothing else) (design D7, D8); verify with tests "Table preselected", "Old QR code after regeneration", "Business QR code while tables are on", "Table QR code while tables are off" and "Feature off"
- [x] 4.3 Implement `POST /guest/orders` (design D6): entry and feature checks, guest name 1–40, inactive/deleted items, printer availability against printer/bridge status, inventory reservation, pending order with `guest_key`/`expires_at`, provider session, idempotency; verify with tests "Inactive item at submit", "Same submit twice", "Print bridge not running", "Only the bar is needed", "No provider configured" and "Guest name required"
- [x] 4.4 Implement `GuestOrderService.confirmPaid` (design D2): row lock, amount/currency check, `sent` with capture time, sale, `TicketPrinting.orderSent`, idempotent; verify with tests "Paid order is printed", "Item deactivated during payment", "Late capture", "Wrong amount" and "Notification repeated" (each ticket printed once)
- [x] 4.5 Add `POST /payments/webhook/payrexx` and `GET /guest/orders/{guestKey}` with provider fetch on return (design D4); verify with tests "Forged notification", "Guest returns before the notification", "Guessing order numbers", and the confirmation payload (order number, name, time, table or counter, lines, amount)
- [x] 4.6 Add `GuestOrderJobs` (expire after 15 min, reconcile pending orders older than 2 min, remove guest names after 90 days) (design D12); verify with tests "Guest never pays", reconciliation printing a paid order without webhook, and "Old guest order"

## 5. Tickets and localization

- [x] 5.1 Add message keys for the paid mark and counter pickup mark in all five bundles, plus guest-facing server messages (design D10); verify with a bundle test that every key exists in en/de/fr/it/es and that the paid mark starts with "SELFORDER" in each
- [x] 5.2 Render guest tickets in `TicketRenderer` (paid mark, guest name, table or counter pickup, guest name on cancellation tickets), wrapped at the paper width; verify with renderer tests "Guest order at a table", "Guest order at the counter", "Staff order unchanged", "Reprint keeps the mark", "Long guest name on 58 mm paper" and "Long mark on 58 mm paper" for both ePOS and ESC/POS output

## 6. QR codes

- [x] 6.1 Add the ZXing core dependency and a QR card PDF renderer on OpenPDF (A4, 2 × 3 cards, vector QR, business name, instruction in business language) (design D8); verify with a test that decodes the QR codes from the generated PDF back to the expected `/order/?t=` URLs
- [x] 6.2 Add `GET /admin/tables/qr-codes.pdf`, `POST /admin/tables/{id}/qr-token` and `GET /admin/self-ordering/qr-code.pdf`, and generate a token for new tables; verify with tests "New table", "Renumbering keeps the QR code", "Stolen QR card", "Waiter cannot regenerate", "Print table cards", "Self-ordering off", "Download the counter card" and "Tables on"
- [x] 6.3 Add to the admin app the QR PDF download and per-table regeneration with confirmation in table administration, plus the business QR download and an "Open ordering monitor" action while `tables` is off; verify with Flutter widget tests that the actions only appear while `self-ordering` is on and the regeneration asks for confirmation

## 7. Guest web app

- [x] 7.1 Create the guest entry point `lib/guest/guest_main.dart` with its own API client (no auth/session imports), entry loading, language selection (browser → business language → switcher), and guest strings in all five ARB files (design D9); verify with widget tests "English tourist in a German business", "Unsupported browser language" and "Sold-out message in Italian", plus a test that the guest library imports nothing from `lib/auth`
- [x] 7.2 Build the menu, cart (quantities, line notes, total in "4.50 CHF" format), guest name field, submit, redirect to payment, and the confirmation/failed/cancelled return handling; follow the phone layout rules below 720 px; verify with widget tests "Guest opens the page", "Guest name required", "Line note", "Confirmation at a table", "Payment cancelled" and the not-available message
- [x] 7.3 Add monitor mode: payment QR (`qr_flutter`), status polling every 2 s, confirmation then reset, 90 s inactivity reset in every state (design D9); verify with widget tests using a fake clock for "Next guest sees nothing of the previous one", "Guest walks away", "Pay on the phone" and "Guest abandons payment on the monitor"
- [x] 7.4 Build the guest app into `/srv/order` in the web image and add the `/order/*` handler to the tenant Caddy site and `POS_HOSTED=true` in `tenant.sh`; verify with `deploy/cloud/selftest.sh` (or a local compose run) that `https://<code>.<domain>/order/?t=<token>` serves the guest app and a suspended tenant answers "not available"

## 8. Staff app: history and warning

- [x] 8.1 Show guest orders in the order history with a guest mark and guest name, add the guest-name filter, and keep reprint; verify with Flutter tests "Paid guest order listed", "Filter by guest name" and "Reprint a guest ticket"
- [x] 8.2 Add `unprintedGuestOrders` to the history polling response and the warning banner (design D13); verify with a backend test and a widget test for "Kitchen printer out of paper"
- [x] 8.3 Add the `self-ordering` switch to the feature settings, shown as not available while `selfOrderingAvailable` is false; verify with a widget test for both states

## 9. Docs and integration

- [ ] 9.1 Write `docs/self-ordering-setup.md` (Payrexx account and sandbox, credentials, webhook URL, TWINT only for CHF, USB printers on a bridge required until `bridge-network-printers`, printing QR cards, setting up an ordering monitor, manual refunds) and link it from README and `docs/operations.md`; verify the documented steps against a Payrexx sandbox run
- [x] 9.2 Regenerate `docs/api/openapi.json` with the guest, webhook and admin endpoints; verify with the existing OpenAPI test and `flutter analyze` / `javac -Xlint:all` in CI
- [ ] 9.3 End-to-end check on a hosted test tenant with the Payrexx sandbox: scan a table QR, pay with a test card and with TWINT test, see the tickets printed once with "SELFORDER BEZAHLT", then repeat without `tables` via the business QR code and on an ordering monitor; record the result in the change

## Workflow follow-up

- Verify the change with `/opsx:verify`, then archive it after review.
