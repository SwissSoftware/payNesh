# Tasks

## 1. Feature `inventory` and schema

- [x] 1.1 Add `backend/src/main/resources/db/migration/V27__inventory.sql` with `installation_settings.feature_inventory`, the stock columns and checks on `menu_item`, and the `stock_movement` table with its indexes (design D1). Verify that `MigrationTest` and `UpgradeMigrationTest` pass and add a `MigrationTest` case asserting that an existing installation has `feature_inventory = false` and all items untracked.
- [x] 1.2 Add `Feature.INVENTORY` (key `inventory`, message `error.feature.off.inventory`, no dependency), read and write it in `SettingsRepository`, and make `Template` apply keep the current `inventory` value (design D4). Add the message key to all five `messages*.properties`. Verify with `FeatureSwitchTest` cases for "Admin switches on inventory" and "Template keeps inventory", and that `BundleConsistencyTest` passes.
- [x] 1.3 Add `Feature.inventory` to `app/lib/settings/settings_models.dart`, its label in the feature settings, and l10n keys in all five `.arb` files. Verify with a `business_features_test.dart` case that the switch is shown and saved, and that `flutter analyze` is clean.

## 2. Stock tracking, receipts, counts, journal (backend)

- [x] 2.1 Create package `ch.paynesh.pos.inventory` with `InventoryRepository` (item stock reads/updates with `FOR UPDATE`, movement inserts and queries) and `InventoryService` with `startTracking`, `stopTracking`, `setMinStock`, `receipt`, `count`, each locking the item row and writing a movement with the staff id (design D1, D2). Verify with `InventoryServiceTest` covering the scenarios "Track a drink", "Tracking on without starting stock", "Tracking off", "Invalid stock rejected", "Minimum stock optional", "Delivery arrives", "Receipt on an untracked item", "Breakage", and "Count without reason", including the 99 999 upper bound on receipts.
- [x] 2.2 Add `InventoryAdminController` under `/admin/inventory` (`GET /items`, `PUT /items/{id}/tracking`, `POST /items/{id}/receipts`, `POST /items/{id}/counts`, `GET /movements`) with admin role and `@RequiresFeature(Feature.INVENTORY)`; `low` is `tracked && minStock != null && stock <= minStock` (design D5). Verify with `InventoryApiTest` cases for "Inventory request with inventory off", "Waiter has no inventory", "Journal of one item", "Stock reaches the minimum", and "Receipt clears the warning".
- [x] 2.3 Keep journal entries when items change: movements store `item_name`, and `menu_item_id` is set to null on delete. Verify with `InventoryApiTest` cases "Renamed item" and "Deleted item" (delete of a never-ordered item with a receipt succeeds and its movements remain), and that `ItemAdminTest` still passes.

## 3. Ordering and cancellation (backend)

- [x] 3.1 In `OrderService.send`, while `inventory` is in the locked feature set, call `InventoryService.reserve` after item validation and before inserting the order: lock tracked items in id order, reject shortages with `error.order.insufficientStock` and `insufficientStock` details, otherwise reduce stock and write one `sale` movement per item with the order id (design D2). Add the message key in all five languages. Verify with `SendOrderTest`/`InventoryOrderTest` cases for "Sale reduces stock", "Order without tracked items", "Last pieces", "Several items short", and "Ordering with inventory off".
- [x] 3.2 Add a concurrency test for "Two waiters, one piece": two threads send an order with the last "Tiramisu" at the same time; exactly one succeeds, the other gets `insufficientStock` with `available = 0`, and the stock is 0. Verify that it passes repeatedly (e.g. 20 iterations) without deadlock.
- [x] 3.3 In `cancelLine` and `voidOrder`, while `inventory` is on, restock each cancelled line of a tracked item up to the not-yet-reversed sale quantity of its order and item, writing a `cancel` movement with `order_line_id` (design D3). Verify with `InventoryOrderTest` cases "Cancel a line", "Void an order", "Line sent before tracking", and "Cancel while inventory is off", and that `CancelAndVoidTest` still passes.
- [x] 3.4 Add `soldOut` to `WaiterMenuController.MenuItemView` (true only while `inventory` is on, the item is tracked, and its stock is 0). Verify with a `WaiterMenuTest` case for "Sold-out tile" (API part) and one asserting `soldOut = false` while `inventory` is off.

## 4. Excel export (backend)

- [x] 4.1 Add `InventoryExcel` (POI, like `SalesReportExcel`) and `GET /admin/inventory/export.xlsx?from&to` with a default of the current month and a maximum of 366 days; sheet 1 the stock list of tracked items, sheet 2 the movements in the period, numbers as numeric cells, times in the installation's local time (design D5). Verify with `InventoryExportTest` cases "Export this month" (parse the file with POI and check both sheets) and "Period too long".

## 5. App

- [x] 5.1 Add `app/lib/inventory/inventory_api.dart` and models for items, movements, tracking, receipt, count, and export. Verify with unit tests that parse sample JSON for items (`tracked`, `stock`, `minStock`, `low`) and movements.
- [x] 5.2 Add `inventory_screen.dart`: items by category with stock, minimum, "low" mark, the count of low items, and the "Low stock" filter; dialogs for tracking on/off with starting stock and minimum, goods receipt, stock count with required reason, the journal of an item or all items for a period, and the Excel export via `export/file_saver`. Use side-by-side layout from 720 px and stacked below (design D6). Verify with widget tests for "Open the inventory", "Filter low items", the count dialog rejecting an empty reason, and "Inventory on a phone" at 360 px without overflow.
- [x] 5.3 Add the inventory entry to `home/home_shell.dart` for admins while `settings.has(Feature.inventory)`. Verify with a widget test that admins see it with the feature on, and that waiters and admins with the feature off do not.
- [x] 5.4 Show `soldOut` items in the menu browser greyed out with "Sold out" and make them not tappable on the order screen. Verify with a `menu_view_test.dart` case for "Sold-out tile" and one for "Back in stock" after a menu refresh.
- [x] 5.5 Handle `error.order.insufficientStock` in `order_screen.dart` like `inactiveMenuItemIds`: keep the draft, mark the affected lines with the available count, show the server message, and refresh the menu. Verify with an `orders_test.dart` case for "Waiter adjusts the order".
- [x] 5.6 Add all new texts to the five `.arb` files and regenerate localizations. Verify that `flutter gen-l10n` and `flutter analyze` are clean and `order_l10n_test.dart` passes.

## 6. Integration checks

- [x] 6.1 Run `cd backend && ./mvnw test` and `cd app && flutter test`, and confirm that all tests pass.
- [x] 6.2 Manual check against a local backend: switch on `inventory`, track "Cola" with 3 and a minimum of 1, send an order with 2 "Cola" (stock 1, marked low), try to send 2 more (rejected with "1 left"), send 1 (tile shows "Sold out"), cancel that line (stock 1, tile available again), record a receipt of 24, export the month, and switch `inventory` off and send 5 "Cola" (accepted, stock unchanged). Verify by checking the journal shows start, sale, sale, cancel, and receipt entries with correct resulting stock.

## Workflow follow-up

- Archive the change after review, which merges `specs/inventory` as a new main spec and updates `business-features`.
