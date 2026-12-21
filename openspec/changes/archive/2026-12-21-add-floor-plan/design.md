# Design

## Context

See proposal.md for why, and `specs/floor-plan/spec.md` for the behavior. Current state:

- `dining_table (id, number, name, active, group_id, qr_token, …)` and `table_group (id, name, display_order)`; `TableRepository` uses `JdbcClient`, `TableService` validates, `TableAdminController` / `TableGroupAdminController` / `TableController` are gated by `@RequiresFeature(Feature.TABLES)`. Latest migration is `V28__self_ordering.sql`.
- Errors use `ApiException` / `Problems` with field errors; the app reads them as `ApiError.fieldErrors`.
- App: `TablesScreen` (admin, `app/lib/admin/tables_screen.dart`), `TablesApi`, `HomeShell` builds sections from features and role; phones (< 720 px, `isPhone` in `app/lib/ui/phone_theme.dart`) show an icon-only bottom bar with "More" after 4 items.
- The menu already has a fixed color palette for tiles (`itemFillColors` and `itemTextColor` in `app/lib/menu/menu_browser.dart`).
- Nothing in the app draws custom graphics yet (no `CustomPainter`, no `InteractiveViewer`).

## Goals / Non-Goals

**Goals:**
- One request to read the whole plan, one request to save it.
- The plan is device-independent: grid cells, not pixels, so phones, tablets, and the web show the same layout scaled.
- The painter is shared between waiter view and admin editor, so both look the same.

**Non-Goals:**
- No interaction with tables on the waiter plan (later: open orders per table).
- No rotation, no free-form polygons, no background image, no undo history beyond "discard changes".

## Decisions

### D1: Storage: columns for placements, one table for decoration
`V29__floor_plan.sql`:
- `floor_plan (id SMALLINT PRIMARY KEY CHECK (id = 1), width SMALLINT NOT NULL DEFAULT 30, height SMALLINT NOT NULL DEFAULT 20)` with the one row inserted.
- `dining_table` gains nullable `plan_x, plan_y, plan_w, plan_h SMALLINT` and `plan_shape VARCHAR(10)` (`ROUND`/`RECT`), with a CHECK that they are all null or all set.
- `table_group` gains nullable `plan_x, plan_y, plan_w, plan_h` with the same all-or-none CHECK.
- `floor_plan_element (id BIGINT identity, kind VARCHAR(10) NOT NULL, x, y, w, h SMALLINT NOT NULL, text VARCHAR(40))`, kinds `WALL`, `BAR`, `ENTRANCE`, `LABEL`.

*Why:* a placement belongs to exactly one table or group, so columns give "deleting a table/group removes it from the plan" and "inactive tables keep their place" for free, with no FK cleanup. Renames and renumbers show up automatically.
*Alternative:* one JSON document for the whole plan. Rejected: deleted tables would linger in the JSON and need cleanup, and number/name/group would have to be joined in by id anyway.

### D2: API
- `GET /floor-plan` (waiter and admin): `{width, height, tables: [{id, number, name, groupId, x, y, w, h, shape}], zones: [{groupId, name, x, y, w, h}], elements: [{id, kind, x, y, w, h, text}]}`. Only active placed tables.
- `GET /admin/floor-plan`: same shape, plus inactive placed tables with `active: false`. The editor takes the not-placed tables from the existing `GET /admin/tables`.
- `PUT /admin/floor-plan` with `{width, height, tables: [{id, x, y, w, h, shape}], zones: [{groupId, x, y, w, h}], elements: [{kind, x, y, w, h, text}]}`. One transaction: set size, clear all table/zone placements, set the listed ones, replace all elements. Returns the new admin plan.
- Validation in a `FloorPlanService` before writing: size 10..100; items within bounds (`x >= 0`, `x + w <= width`, same for y); tables 1..10 cells per side; zones and elements 1..width/height; duplicate or unknown table/group ids; element kind; text ≤ 40, required for `LABEL`. Field errors use paths like `tables[3]`, and the message names the table number or group, so the editor can show which item is wrong.
- All three endpoints `@RequiresFeature(Feature.TABLES)`; `/admin/**` is already admin-only in `SecurityConfig`.

*Why whole-document PUT:* the editor works on a local copy and saves once (spec "Save the plan as a whole"); one transaction makes "all or nothing" trivial. Last save wins between two admins, which is acceptable for a layout edited rarely.

### D3: Group color by group id
A group's color is `itemFillColors[groupId % itemFillColors.length]`, ungrouped tables use `surfaceContainerHighest`. Computed in the app; no column.

*Why:* stable across reordering and renaming, no admin UI needed. *Alternative:* color picker per group. Deferred; can be added later as a nullable column overriding the default.

### D4: Shared rendering: `FloorPlanView` widget
`app/lib/floorplan/` gets `floor_plan_models.dart`, `floor_plan_api.dart`, and `FloorPlanView`: an `InteractiveViewer` (min scale fits the whole plan, max 4×) around a fixed-size `Stack` sized `width × height × cellSize`. Zones are drawn first (translucent fill, border, name top-left), then elements (wall dark bar, bar counter brown-ish fill, entrance a door icon, label text), then tables (circle or rounded rect in group color, number large, name small, ellipsized). Widgets in a `Stack` instead of a `CustomPainter`, so widget tests can find tables by key (`plan-table-<number>`) and text, and semantics read out table numbers.

### D5: Admin editor in the Tables screen
`TablesScreen` gets a `SegmentedButton` "List | Plan" above the toolbar. "Plan" shows `FloorPlanEditor`:
- **≥ 720 px:** left panel with plan size fields, the list of not-placed tables (`Draggable`), the decoration kinds (`Draggable`), and, under "Group zones", each group without a zone (`Draggable`). The canvas is the same `FloorPlanView` with `DragTarget` cells; dropping snaps to the cell under the drop point. Tapping an item selects it and shows a properties panel: position/size steppers, shape (tables), text (elements), "Remove from plan". Selected items can also be dragged on the canvas to move; a corner handle resizes. Inactive tables are drawn faded.
- Edits change a local `FloorPlanDraft`; "Save" calls `PUT`, shows field errors in a snackbar and highlights the item; "Discard" reloads. Switching to "List" or leaving the section with a dirty draft asks first (`PopScope` plus the segment handler).
- **< 720 px:** read-only `FloorPlanView` plus a hint text; no edit controls.

*Why in the Tables screen and not a new admin section:* the plan is part of table management, and the phone bar's "More" sheet is already long.

### D6: Waiter section
`HomeShell` adds section `floorplan` (`Icons.map_outlined`, label "Floor plan") after `items`, for all non-station users while `tables` is on. It loads `GET /floor-plan` on open and has a refresh button; no polling (the plan changes rarely). Empty plan (no tables, zones, or elements) shows the "not set up yet" message.

*Placement in the nav:* after `items`, so the existing bar positions of order and history do not move; on phones with customers or invoices on it ends up in "More".

## Risks / Trade-offs

- [Drag and drop with `InteractiveViewer` zoom gets fiddly] → the editor canvas disables pan while dragging an item and offers a zoom slider instead of pinch on desktop; position steppers in the properties panel are the precise fallback.
- [Two admins editing at the same time overwrite each other] → last save wins; acceptable for a rarely edited layout. Saving with a table deleted meanwhile fails with a field error and the admin reloads.
- [Migration number clash with other open changes] → `V29` is free today; check again before merging.
- [Many tables make labels unreadable on phones] → the plan starts fitted and can be zoomed; names are ellipsized, numbers always shown.

## Migration Plan

`V29__floor_plan.sql` only adds nullable columns, one table, and one row; existing installations start with an empty 30 × 20 plan. Rollback: the app ignores the new endpoints; the columns can stay.
