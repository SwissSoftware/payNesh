# Proposal

## Why

Businesses that sell counted goods (bottled drinks, cakes of the day, retail products in a salon) have no way to know in paynesh how many pieces are left. Staff sell items that are already gone, and admins count by hand. Many installations (services, made-to-order food) do not need this, so the inventory must be optional and must not change anything for them.

## What Changes

- **New feature `inventory`**: admins switch it on and off like the other features. It is off by default and on existing installations. Business templates do not change it.
- **Stock per item**: while `inventory` is on, admins can turn on stock tracking for single menu items. A tracked item has a stock in whole pieces (0 to 99 999) and an optional minimum stock. Untracked items (e.g. "Haircut", "Margherita") stay unlimited.
- **Selling reduces stock**: sending an order reduces the stock of each tracked item by the ordered quantity, in the same transaction.
- **Not enough stock blocks the order**: if a tracked item has less stock than ordered, the whole order is rejected and the response names the items and their remaining stock, like inactive items today. Items with stock 0 are shown as "sold out" in the order screen and cannot be added.
- **Cancellations restock**: cancelling a line or voiding an order adds the quantity back, but only for lines that reduced stock when sent.
- **Stock changes by admins**: goods receipt (add pieces) and stock count (set the counted amount, with a reason).
- **Movement journal**: every stock change (start of tracking, receipt, count, sale, cancellation) is recorded with time, quantity, resulting stock, person, and reason or order reference.
- **Minimum stock warning**: items at or below their minimum stock are marked "low" in the inventory screen, which can filter for them.
- **Excel export**: the stock list and the movements of a chosen period as one `.xlsx` file.
- **New inventory screen** for admins (wide screens and phones), shown only while `inventory` is on.
- Switching `inventory` off hides these functions, stops reducing stock, and keeps all stock and journal data, as for the other features.

## Capabilities

### New Capabilities

- `inventory`: stock per menu item, stock checks and reductions when ordering, restocking on cancellation, goods receipt and stock counts, the movement journal, minimum stock warnings, the inventory screen, and the Excel export.

### Modified Capabilities

- `business-features`: "Feature set" adds the feature `inventory`. "Business templates" states that applying a template leaves `inventory` unchanged.

## Impact

- **Database**: new migration `V27__inventory.sql` with `installation_settings.feature_inventory`, stock columns on `menu_items`, and a new `stock_movements` table.
- **Backend**: `settings/Feature.java`, `SettingsRepository`, `Template` (keeps `inventory`); new package `ch.paynesh.pos.inventory` (service, repository, admin controller, Excel export with Apache POI, already a dependency); `order/OrderService.send`, `cancelLine`, and `voidOrder` call the inventory service; `menu/WaiterMenuController` returns a sold-out flag; menu item deletion keeps journal entries.
- **API**: new `/admin/inventory/**` endpoints (gated by `@RequiresFeature(INVENTORY)`); new conflict `error.order.insufficientStock` with `insufficientStock` details on `POST /orders`; `GET /menu` items gain `soldOut`.
- **App**: `Feature.inventory` in `settings_models.dart` and the feature settings; new `app/lib/inventory/` screen and API; navigation entry in `home_shell.dart`; sold-out tiles and the new send error in the order screen; texts in all five `.arb` files.
- **No change** for installations that keep `inventory` off.
