# Design

## Context

See proposal.md for motivation and specs/inventory/spec.md for the behaviour.

- Features are one boolean column each on `installation_settings` (V16) and the `Feature` enum; `@RequiresFeature` + `FeatureGate` reject requests for features that are off. Templates (`Template.java`) set the full feature set today.
- `OrderService.send` takes a shared lock on the feature row (`lockFeaturesForOrder`), validates items (inactive/deleted → whole order rejected with `inactiveMenuItemIds`), then inserts the order and lines and hands them to printing, all in one transaction. `cancelLine` and `voidOrder` lock the order row first.
- Order lines reference `menu_item` with `ON DELETE RESTRICT`, so an ordered item can never be deleted; never-ordered items can.
- The backend uses `JdbcClient` repositories and Flyway migrations (latest `V26`); Apache POI is already used by `SalesReportExcel`.
- The app reads features from `GET /settings` (`settings_models.dart`), and the order screen already marks lines from a conflict's `inactiveMenuItemIds`.

## Goals / Non-Goals

**Goals:**
- Exact stock under concurrent sends, with no overselling.
- Zero behaviour change and no extra queries worth mentioning while `inventory` is off.
- An append-only journal that explains every stock value.

**Non-Goals:**
- Ingredients, recipes, units other than pieces, purchase prices, stock valuation, suppliers, or multiple storage locations.
- Showing stock numbers to waiters (only "sold out").
- Stock changes from invoices or invoice cancellations; only order sending, line cancellation, and voiding touch stock.
- Automatic reorder or notifications outside the inventory screen.

## Decisions

### D1 Data model: stock on `menu_item`, journal in `stock_movement`

Migration `V27__inventory.sql`:
- `installation_settings.feature_inventory BOOLEAN NOT NULL DEFAULT FALSE` (existing installations: off).
- `menu_item.stock_tracked BOOLEAN NOT NULL DEFAULT FALSE`, `stock_qty INTEGER NULL CHECK (0..99999)`, `stock_min INTEGER NULL CHECK (0..99999)`, plus `CHECK (NOT stock_tracked OR stock_qty IS NOT NULL)`.
- `stock_movement(id, created_at, menu_item_id NULL REFERENCES menu_item ON DELETE SET NULL, item_name, kind CHECK IN ('start','receipt','count','sale','cancel'), delta, stock_after, staff_id REFERENCES staff, note NULL, order_id NULL REFERENCES orders, order_line_id NULL REFERENCES order_line)`, index on `(created_at)` and `(menu_item_id, created_at)`.

Why on `menu_item` rather than a separate `stock_item` table: the scope is one stock per menu item (user decision), and the item row is what `send` already reads and can lock. A separate table would only pay off for recipes, which are a non-goal. The item name is copied into the journal so entries survive renames and deletions (`ON DELETE SET NULL`).

### D2 Concurrency: lock tracked item rows in id order inside `send`

After the existing feature lock and item validation, while `inventory` is on, `InventoryService.reserve(lines)` runs `SELECT … FROM menu_item WHERE id IN (…) AND stock_tracked FOR UPDATE ORDER BY id`, sums quantities per item, collects shortages, and throws `ApiException.conflict("error.order.insufficientStock", names)` with details `insufficientStock: [{menuItemId, name, available}]` before anything is inserted. Otherwise it updates `stock_qty` and writes one `sale` movement per item after the order lines are inserted (so `order_id` is known; one movement per item, `order_line_id` null, since several lines may share an item).

Alternatives: optimistic `UPDATE … SET stock_qty = stock_qty - ? WHERE stock_qty >= ?` per item is equally safe but cannot report all shortages at once in one pass without rollback juggling; a serializable transaction would add retry logic. Locking in id order avoids deadlocks between two sends; cancellations lock the order first and then item rows, and no path locks items before an order, so there is no lock-order cycle.

Admin stock changes (receipt, count, tracking on/off) lock the same item row, so they serialize with sales.

### D3 Restock only what was deducted

To know whether a cancelled line reduced stock, the sale is recorded per order and item, and cancellations restock per line: on `cancelLine`/`voidOrder`, while `inventory` is on, for each line being cancelled whose item is tracked, the service checks that the order has a `sale` movement for that item that is not yet fully reversed (sum of `sale` deltas + `cancel` deltas for that order and item < 0), adds back `min(line.qty, remaining)`, and writes a `cancel` movement with `order_line_id`. This covers lines sent before tracking or while the feature was off (no `sale` movement → no restock) and tracking turned off and on in between (a new `start` resets the stock; old orders still have their sale, so the spec's "only while the item is tracked" holds, and restocking such a line is correct because the counted start value did not include it — accepted, see Risks).

Alternative: a `stock_deducted` flag on `order_line`. Rejected because one sale movement per item and order is simpler to report, and the journal already holds the truth.

### D4 Feature gate and templates

`Feature.INVENTORY("inventory", "error.feature.off.inventory", null)`, no dependency. `Template.apply` keeps the current value of `inventory` (templates only own the five existing features). Inventory endpoints use `@RequiresFeature(Feature.INVENTORY)` and admin role. `OrderService` reads `inventory` from the feature set it already locks, so turning the feature off cannot race a send.

### D5 API

Under `/admin/inventory` (admin only, feature-gated):
- `GET /items` → categories with items: `id, name, tracked, stock, minStock, low`.
- `PUT /items/{id}/tracking` `{tracked, stock?, minStock?}` → start/stop tracking (start writes a `start` movement); also used to change `minStock`.
- `POST /items/{id}/receipts` `{qty, note?}`; `POST /items/{id}/counts` `{stock, reason}`.
- `GET /movements?from&to&itemId?` → newest first.
- `GET /export.xlsx?from&to` → two sheets, built like `SalesReportExcel` (numbers as numeric cells, local time from the installation time zone).

`GET /menu` items gain `soldOut: boolean` (true only while `inventory` is on, tracked, and `stock_qty = 0`). Validation errors reuse `ApiException.validation` with new message keys.

### D6 App

- `Feature.inventory` in `settings_models.dart` and the feature switch list; l10n keys in all five `.arb` files.
- New `app/lib/inventory/` (`inventory_api.dart`, `inventory_screen.dart`, dialogs for tracking, receipt, count, journal, export via the existing `export/file_saver`). Layout follows the menu admin pattern: list + detail side by side ≥ 720 px, stacked below.
- `home_shell.dart`: entry for admins while `settings.has(Feature.inventory)`.
- Menu tiles: `soldOut` items greyed with "Sold out" and not tappable; the order screen handles `error.order.insufficientStock` like `inactiveMenuItemIds` (keep the draft, mark lines, show available counts), then refreshes the menu.

## Risks / Trade-offs

- [Item row locks add contention for popular items during rush hour] → locks are held only for the short send transaction, which already holds a feature share lock; only tracked items are locked.
- [Waiters see "sold out" only after a menu refresh, so a draft may still contain a sold-out item] → the server is the authority; the rejection names the item and the app refreshes the menu immediately.
- [Restocking a line sold before tracking was restarted can overstate stock (D3)] → rare (needs tracking off/on between sale and cancellation); visible in the journal and correctable with a count.
- [Journal grows without bound] → one row per item per order; indexed by time; export and view are period-limited.

## Migration Plan

1. Deploy `V27__inventory.sql`; all columns default to off/untracked, so existing installations behave unchanged.
2. Deploy backend and app together; an older app ignores `soldOut` and the new feature key, and still gets correct rejections from the server.
3. Rollback: switch `inventory` off (no stock logic runs). The migration is additive; a downgrade of the backend leaves the extra columns and table unused.
