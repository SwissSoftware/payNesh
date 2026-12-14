# Proposal

## Why

On a phone, the payNesh order screen shows far fewer products than PayMash on the same device (see the reference screenshot `openspec/changes/payMash.jpeg`). Several fixed rows take space from the product grid: the "Products per row" selector, the full-width table line, and the customer field. Image tiles also repeat the price under every image, and the tiles have wide gaps. Waiters need to see and tap more products without scrolling.

## What Changes

- **Image tiles on the order screen show no price.** A product with an uploaded image shows the image and the name only. Products without an image keep their compact coloured tile with name and price. The read-only menu view keeps the price on every tile.
- **Amount before currency on the order screen.** Prices on the order screen's tiles and the order total read "4.50 CHF" instead of "CHF 4.50". Other screens (history, invoices, reports, customers, menu admin, menu view) are unchanged.
- **Slightly bigger product tiles with less space between them.** The gap between tiles and the padding around the grid shrink, so each tile gets a little wider and taller and more tiles fit on the screen. The automatic column count does not change.
- **"Products per row" moves behind an icon.** The row with the "Products per row" label and dropdown is removed. The same choice (Auto, 1–4) is offered from a small grid icon at the end of the category chip row. The stored choice is kept.
- **Table and customer collapse into the order bar on phones.** On phones, the full-width table line and customer field are no longer shown while the order is collapsed. Instead, the order bar shows a compact table chip (with the table number) and a customer icon button. Tapping the chip opens the table picker; tapping the icon opens the customer picker. Expanding the order shows the full table line and customer field again. Tablets and wide screens are unchanged.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `menu-catalog`: "Waiter menu view" changes: image tiles on the order screen show no price, tiles are spaced more tightly, and the products-per-row choice sits behind an icon.
- `order-taking`: "Chosen table always visible" and "Collapsible order on phones" change: on phones the collapsed order bar shows a compact table chip and a customer button instead of the full table line and customer field. A new requirement puts the amount before the currency on the order screen.
- `phone-usability`: "Key order information emphasised on phones" changes its example total from "CHF 38.00" to "38.00 CHF", and the table number in the compact chip must still be at least 16 px.

## Impact

- `app/lib/menu/menu_browser.dart`: tile layout (no price on image tiles in order mode), gap and padding constants, products-per-row control moved into the chip row, price format in order mode.
- `app/lib/menu/menu_screen.dart`: unchanged behaviour (read-only mode keeps price and "CHF 4.50").
- `app/lib/orders/order_screen.dart`: `_DraftPanel` collapsed bar gets a table chip and customer button on phones; the total uses "38.00 CHF".
- Tests: `app/test/menu_view_test.dart`, `app/test/orders_test.dart`, `app/test/phone_usability_test.dart`, `app/test/salon_orders_test.dart`, `app/test/customers_test.dart`, `app/test/business_features_test.dart`, and `app/test/support/table_picker.dart` where they find the columns dropdown, the table line, the customer field, or "CHF …" text on the order screen.
- No backend or API changes.
