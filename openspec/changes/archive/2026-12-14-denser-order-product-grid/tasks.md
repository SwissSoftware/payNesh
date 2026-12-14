# Tasks

## 1. Product tiles on the order screen (menu-catalog, order-taking "Amount before currency")

- [x] 1.1 Add `forOrdering` (default `false`) to `MenuBrowser` and `MenuTile` in `app/lib/menu/menu_browser.dart`, and pass `forOrdering: true` from `OrderScreen` (design D1). Verify `MenuScreen` still compiles unchanged and `flutter analyze` is clean.
- [x] 1.2 In order mode, render image tiles with image and name only (duration as "N min" if set, no price), also when the image fails and the placeholder is shown. Verify with new tests in `app/test/menu_view_test.dart` or `app/test/orders_test.dart`: image tile on the order screen has no `menu-tile-price-<id>` price text; the read-only menu view still shows it; duration-only text on an image tile.
- [x] 1.3 In order mode, format compact-tile prices as `'<price> <currency>'` (and `'<price> <currency> · N min'` with duration). Verify with a test that a compact tile on the order screen shows "4.50 CHF" and with currency EUR shows "4.50 EUR", while the menu view keeps "CHF 4.50".
- [x] 1.4 Set grid `_padding = 8`, `_gap = 4`, keeping the Auto column count on the old formula (design D2). Verify with a 360-px test that Auto gives 2 columns with tiles ≤ 4 px apart and wider than 162 px, and a 3-per-row test at 360 px without overflow; run `flutter test test/menu_view_test.dart`.

## 2. Products-per-row behind an icon (menu-catalog)

- [x] 2.1 Replace the "Products per row" row with a `PopupMenuButton<int>` (key `menu-columns-selector`, grid icon, tooltip "Products per row") at the end of the category chip row, with checked items keyed `menu-columns-option-<n>` (design D3). Verify no "Products per row" text row is rendered and the stored preference still restores after restart.
- [x] 2.2 Update tests that read `DropdownButton<int>` by `menu-columns-selector` (`app/test/menu_view_test.dart`, `app/test/orders_test.dart`) to open the popup and read the checked item instead. Verify `flutter test test/menu_view_test.dart test/orders_test.dart` passes.

## 3. Collapsed order bar with table chip and customer button (order-taking, phone-usability)

- [x] 3.1 Build a table chip (key `table-chip`, number at ≥ 16 px, "Table?" when none, max width with ellipsis, error colour on `_tableError`, opens `_openPicker`) and a customer `IconButton` (key `order-customer-button`, filled icon and "Customer: <name>" tooltip/semantics with a customer, error colour on `_customerError`, opens `_pickCustomer`) in `_OrderScreenState.build` and pass them to `_DraftPanel` (design D4). Verify `flutter analyze` is clean.
- [x] 3.2 In `_DraftPanel`, when `compact && !expanded`, hide the `_CustomerField` and `_TableLine`, put the chip and button at the start of the summary bar, and limit the expand/collapse tap area to the count/total/icon part. Expanded and wide layouts stay as today. Verify with phone-size tests in `app/test/phone_usability_test.dart`: collapsed shows `table-chip` and no `table-line`/`order-customer`; tapping the chip opens `table-sheet` without toggling the panel; expanding shows the full table line and customer field.
- [x] 3.3 Show `_customerError` as error text above the send button while collapsed (key `customer-error`) and turn the chip/button to the error colour on their errors (design D5). Verify with a phone test: `tables` off, `customers` on, confirm without customer → nothing sent, `customer-error` shown, button in error colour; and sending without a table opens the picker with the chip in error colour.
- [x] 3.4 Change the two `order-total` texts to `'<amount> <currency>'` (design D6). Verify existing total assertions in `app/test/orders_test.dart`, `app/test/salon_orders_test.dart`, `app/test/business_features_test.dart` are updated to "27.00 CHF"-style text and order history / report / invoice tests still expect their old format.
- [x] 3.5 Add a 360-px phone test with `tables` and `customers` on, table "TERRACE10", a customer, 12 items and a total of 1234.50: collapsed bar shows chip, customer button, total and expand icon with no overflow exceptions, and the chip text and total are ≥ 16 px and the chip ≥ 48 px high. Extend `app/test/support/table_picker.dart` so `openPicker` taps `table-chip` when `table-line` is not present.

## 4. Integration check

- [x] 4.1 Run `flutter analyze` and the full `flutter test` suite in `app/`; both pass.
- [x] 4.2 Run the app on a ~360×800 phone viewport (web or emulator) with a menu that has image and non-image items, compare with `openspec/changes/payMash.jpeg`, and confirm: no price on image tiles, "x.xx CHF" on compact tiles and the total, tighter grid, grid icon for products per row, and table chip / customer button in the collapsed bar.
