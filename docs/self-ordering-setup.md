# Self-ordering setup

Guide for **self-ordering** (change `self-ordering`): guests order and pay on their own phone, from a QR code on their
table, from one QR code for the whole business, or on an ordering monitor in the shop. A guest order is printed only
after its payment was captured, so a ticket marked **SELFORDER BEZAHLT** (English: *SELFORDER PAID*) is always paid.

Self-ordering is only available on **hosted installations** (`https://<code>.<domain>`), because guests' phones must
reach the installation from the internet. On an on-site server the switch is shown as not available.

## 1. What you need

- A hosted installation, see [cloud-operations.md](cloud-operations.md).
- A **Payrexx** merchant account ([payrexx.com](https://www.payrexx.com)). Payrexx takes the card and TWINT payments;
  the money goes to your Payrexx account, never through PayNesh.
- Printers for the categories guests can order, connected through a **print bridge** (USB printers on a device that
  runs the bridge, see [printing.md](printing.md), *USB printers and the print bridge*). Hosted installations cannot
  reach network printers in your restaurant directly. Until network printers can be printed through the bridge
  (change `bridge-network-printers`), a category whose only ticket printer is a network printer cannot be ordered by
  guests: the guest page then says that self-ordering is not available.

## 2. Payrexx account

1. Create the Payrexx account and finish its verification (KYC), so that Payrexx pays out to your bank account.
2. Note your **instance name**: it is the first part of your Payrexx address, e.g. `baeren` for
   `baeren.payrexx.com`.
3. In the Payrexx dashboard, open **API & Plugins** and copy the **API secret** of the instance.
4. Activate the payment methods you want: credit and debit cards (Visa, Mastercard) and **TWINT**. TWINT is only
   offered for installations in **CHF**; installations in EUR only offer cards.
5. Open **Webhooks** and add a webhook:
   - URL: `https://<code>.<domain>/api/payments/webhook/payrexx`, e.g. `https://baeren.paynesh.ch/api/payments/webhook/payrexx`
   - Type: **JSON** (form data works too)
   - Events: transactions

   The webhook only tells PayNesh to look: PayNesh then asks Payrexx itself for the payment status with your API
   secret, so a forged notification changes nothing. Without the webhook, paid orders are still printed, but only
   by the reconciliation that runs every minute (up to about 3 minutes after the payment).

### Testing with the sandbox

Payrexx offers a test mode for its instances (ask Payrexx support to set up a test instance, or switch the instance
to test mode in the dashboard). In test mode, Payrexx shows test card numbers and a TWINT test flow on its payment
page; no money moves. Use the test instance's name and API secret in step 3, place a few orders, and switch to the
live instance before opening for guests.

## 3. Switch self-ordering on

1. Log in as admin and open **Settings**.
2. Under **Online payment**, choose **Payrexx** as provider, enter the instance name and the API secret, and tap **Save**.
   The secret is never shown again; leave the field empty to keep the saved one.
3. Tap **Test credentials**. "The payment provider accepted the credentials" means Payrexx accepted them. Otherwise check the instance name and
   the secret.
4. Under **Features**, switch on **Self-ordering**.

While the feature is off, or no payment provider is saved, the guest page says "Self-ordering is currently not
available, please order with the staff" and shows no menu.

## 4. QR codes

Which QR code guests use depends on the **Tables** feature.

### With tables

Every table has its own QR code; the table is preselected on the guest page and cannot be changed by the guest.

1. Open **Tables** and tap **QR codes**. The PDF has one card per active table (A4, six cards per page with cut marks),
   sorted like the waiter's table list, with the table number and name, your business name, and a short instruction.
2. Print the PDF, cut the cards, and place them on the tables.
3. A new table gets its own QR code at once; print its card again. Renumbering or renaming a table keeps its QR code.
4. If a card was stolen or copied, tap the **New QR code** button next to the table and confirm: the old card stops working
   at once. Print and place the new card. Orders already waiting for payment keep their table.

The business QR code (below) does not work while tables are on: guests are asked to scan the code on their table.

### Without tables (pickup at the counter)

Guests order for pickup at the counter; tickets and the guest's confirmation say **ABHOLUNG AN DER THEKE** (*PICKUP AT
COUNTER*).

1. Open **Settings**; under **Ordering at the counter**, tap **Download QR code**.
2. Print the card and place it at the counter, on the shop window, or on flyers.

Table QR cards do not work while tables are off.

## 5. Ordering monitor

Without tables, a tablet or touch screen in the shop can serve as an ordering monitor.

1. On the monitor device, log in as admin, open **Settings → Ordering at the counter**, and tap **Open ordering
   monitor**. The guest page opens in a new browser tab in monitor mode. You can log out of the staff app afterwards
   and bookmark the monitor page; it needs no login.
2. Put the browser in full-screen or kiosk mode.

On the monitor, the guest chooses items and enters a name; the monitor then shows a QR code of the payment page. The
guest scans it and pays on their own phone; the monitor shows the confirmation within a few seconds and starts a new,
empty order after 15 seconds. After 90 seconds without input, the monitor discards the cart and starts over, also
while it waits for a payment (the unpaid order then expires like any other).

## 6. How guest orders behave

- A submitted order waits for payment for at most **15 minutes**. It is neither printed nor counted, and it is not
  shown in the order history. Its stock (with **Inventory**) is reserved in the meantime.
- Once the payment is captured, the order is sent: its tickets print with the paid mark, the guest name, and the table
  or the counter pickup mark, and it appears in the order history with a guest mark and the guest's name.
- If the guest cancels the payment, the cart is kept and the guest can pay again.
- A payment that is captured after the 15 minutes is still accepted and printed.
- If a paid order's tickets are not printed after 5 minutes, for example because the kitchen printer has no paper, the
  order history shows a red warning with the guest's name, the table, the time, and the reason. Fix the printer, then
  **Reprint** in the order detail.
- Guest names are removed from orders after 90 days.

## 7. Refunds

PayNesh does not refund payments. If an order cannot be served, void it in the order history as usual (so it is not
counted), then refund the payment by hand in the Payrexx dashboard under **Transactions**. The order number is the
transaction's reference.

## 8. Troubleshooting

| Symptom | Check | Fix |
|---|---|---|
| Guest page: "Self-ordering is currently not available" | Is **Self-ordering** on? Payment provider saved and **Test credentials** ok? Are the printers of the ordered categories online (print bridge running, printer state not *offline*)? | Switch on, save credentials, start the print bridge |
| Guest page: "This QR code is no longer valid" | Was the table's QR code regenerated, the table deactivated or deleted? | Print the table's current card |
| Guest page: "Please scan the QR code on your table" | Tables are on and the business QR code was used | Use table cards, or switch tables off |
| Paid order printed only after a few minutes | Webhook set up in Payrexx (section 2, step 5)? | Add the webhook |
| Red warning "Paid guest orders not printed" | Printer state in **Printers** | Add paper, close the cover, start the print bridge, then **Reprint** |
| **Test credentials**: "The payment provider rejected the credentials" | Instance name (without `.payrexx.com`) and API secret | Copy the secret again from **API & Plugins** |
