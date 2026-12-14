# Design

## Context

See proposal.md (Why). Current state, from the code:

- `MenuBrowser` (`app/lib/menu/menu_browser.dart`) is shared by the order screen (`OrderScreen`, with `onItemTap`) and the read-only menu view (`MenuScreen`, without `onItemTap`). It renders a horizontal chip row, then a separate "Products per row" row with a `DropdownButton<int>` (key `menu-columns-selector`, stored in SharedPreferences as `menu_products_per_row`), then a `ListView` of rows built by hand with `_padding = 12`, `_gap = 12`, `_maxTileWidth = 180`, `_imageAspectRatio = 0.8`.
- `MenuTile` puts name and price under the image on image tiles, and name and price on the fill colour on compact tiles. The price text is `'$currency ${item.price}'` (plus ` · N min`).
- `_DraftPanel` in `app/lib/orders/order_screen.dart` always renders the `_CustomerField` (an outlined `InputDecorator`, ~72 px) and the `_TableLine` (`ListTile`, 56 px on phones) above the lines, also when collapsed. The collapsed summary bar shows "N items · CHF total" and an expand icon. Totals use `'$currency ${formatAmount(total)}'`.
- `isPhone(context)` (< 720 px) decides the phone layout; `compact` in `_DraftPanel` is `!wide`.

## Goals / Non-Goals

**Goals:**
- Free roughly one chip-row's height (products-per-row row) plus ~130 px (table line + customer field) on phones for the grid.
- Keep every existing interaction reachable in one tap from the order screen.
- Keep the read-only menu view and all other screens visually unchanged, apart from tile spacing.

**Non-Goals:**
- No breadcrumb/category navigation like PayMash; the category chip row stays.
- No change to the wide (tablet) order panel layout, apart from the total's currency position.
- No global currency formatting helper for the whole app; only the order screen changes format.
- No backend or API changes.

## Decisions

### D1: An `orderMode` flag on `MenuBrowser`/`MenuTile` instead of a second widget
`MenuBrowser` gets a `bool forOrdering` (default `false`); `OrderScreen` passes `true`. `MenuTile` receives it and, when `true`, (a) omits the price on image tiles and (b) formats the compact-tile price as `'${item.price} $currency'`. With duration: image tile in order mode shows only `'N min'`; compact tile shows `'4.50 CHF · 60 min'`.
*Alternative:* derive the mode from `onItemTap != null`. Rejected: implicit, and `onItemTap` is set to `null` while sending, which would flicker prices in and out.

### D2: Tighter grid constants, same auto column count
Set `_padding = 8`, `_gap = 4`. Auto columns keep the old formula using the old spacing (`max(1, (width / (180 + 12)).ceil())` computed on `constraints.maxWidth - 24`), so a phone that showed 2 columns still shows 2, and each tile becomes wider by the freed space (about 8 px on a 360 px phone). Image tiles in order mode lose the price line, so the image area grows within the same aspect ratio. Compact tile height is unchanged (`compactTileHeight`) because it still has name + price.
*Alternative:* change `_maxTileWidth` to get 3 columns on phones like PayMash. Rejected: the user asked for slightly *bigger* tiles; 3 columns remains available via the products-per-row choice.

### D3: Products-per-row as a `PopupMenuButton` at the end of the chip row
The chip row becomes `Row(children: [Expanded(SingleChildScrollView(chips)), PopupMenuButton<int>])`. The button keeps key `menu-columns-selector`, uses `Icons.grid_view` with tooltip "Products per row", and lists `Auto, 1, 2, 3, 4` as `CheckedPopupMenuItem`s with keys `menu-columns-option-<n>` (0 = Auto). Persistence logic (`_selectProductsPerRow`, `_restoreProductsPerRow`) is untouched. The button is a standard `IconButton`-sized target (48 px).
*Alternative:* move the choice to Settings. Rejected: it is a per-device, in-the-moment layout preference that waiters change while looking at the grid.

### D4: Compact table chip and customer button in the collapsed bar (phones only)
In `_DraftPanel`, when `compact && !expanded`:
- Do not render the `customer` field or `tableLine` rows.
- The summary bar row becomes: `[table chip] [customer IconButton] Flexible(count) · total [expand icon]`.
- Table chip: an `ActionChip`/`InputChip` (key `table-chip`) with `Icons.table_restaurant_outlined` and the table number at `titleMedium` (≥ 16 px on the phone theme), or "Table?" when none is chosen; max width ~120 px with ellipsis for long labels; error colour border/icon when `_tableError != null`. `onPressed` → `_openPicker`. Minimum height 48 px via `materialTapTargetSize: padded`.
- Customer button: `IconButton` (key `order-customer-button`), `Icons.person_outline` without customer, `Icons.person` (filled, primary colour) with one; tooltip and semantics "Customer: <name>" or "Choose a customer"; error colour when `_customerError != null`. `onPressed` → `_pickCustomer`. Clearing an optional customer stays in the expanded field.
- The tap target for expand/collapse moves from the whole bar to the count/total/expand-icon area, so taps on the chip and the button do not toggle the panel (spec phone-usability "Spacing between adjacent controls").
When `compact && expanded`, or not compact, the existing `_CustomerField` and `_TableLine` render as today.

`_DraftPanel` gets two new parameters, the table chip and the customer button widgets, built in `_OrderScreenState.build` next to the existing `tableLine`/`customer` so state and callbacks stay in one place.

*Alternative:* move table and customer into the `AppBar` of `HomeShell`. Rejected: the app bar belongs to the shell, is shared by all sections, and would need the order state lifted out of `OrderScreen`.
*Alternative:* only shrink the two rows. Rejected: still two rows; the user asked for them to be hidden until tapped.

### D5: Errors for hidden fields while collapsed
When collapsed, `_customerError` is not visible in a field. It is shown as a line of error text above the send button (same slot and style as `send-error`, key `customer-error`), and the customer button turns to the error colour. The table error already opens the picker; the chip turns to the error colour.

### D6: Currency order only where the order screen formats amounts
Two places change: `MenuTile` price in order mode (D1) and the two `order-total` texts in `_DraftPanel` → `'${formatAmount(total)} $currency'`. No shared formatter is introduced, since other screens intentionally keep "CHF 4.50".

## Risks / Trade-offs

- [Collapsed bar crowding on 360 px phones with a long table label, a customer, and a 4-digit total] → chip has a max width with ellipsis; the item count is `Flexible` and shortens first; the total stays whole. Covered by a 360 px widget test (phone-usability scenario "Collapsed bar fits a narrow phone").
- [Waiters lose the at-a-glance table name and group while collapsed] → the number is the key information and stays visible; name and group appear when expanded and in the picker.
- [Price no longer visible on image tiles] → the price is still visible in the expanded lines and in the total after adding; this matches the user's request and PayMash.
- [Existing widget tests find `DropdownButton<int>` by key `menu-columns-selector`, tap `table-line`, `order-customer`, or expect "CHF x" on the order screen] → update tests and helpers (`test/support/table_picker.dart`) in the same change; keys `menu-columns-selector` and `menu-columns-option-<n>` are reused to keep churn low.

## Migration Plan

Client-only Flutter change; ships with the next app build. The stored `menu_products_per_row` preference is reused unchanged. Rollback is reverting the app build.
