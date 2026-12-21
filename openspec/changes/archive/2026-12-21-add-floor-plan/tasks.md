# Tasks

## 1. Backend: schema (spec: floor-plan)

- [x] 1.1 Add `V29__floor_plan.sql` with `floor_plan` (one row, 30 × 20), nullable placement columns on `dining_table` (with `plan_shape`) and `table_group`, all-or-none CHECKs, and `floor_plan_element` (design D1). Verify with `FloorPlanSchemaTest`: the default row exists, partial placements are rejected by the CHECK, deleting a group or table removes its placement

## 2. Backend: floor plan API (spec: floor-plan)

- [x] 2.1 Add `FloorPlanRepository` and `FloorPlanService` with read (waiter: active placed tables; admin: also inactive) and the whole-plan replace in one transaction with validation (design D2). Verify with service tests: size 9/101 rejected, table out of bounds rejected naming the table, shrinking past a placed table rejected, unknown or duplicate table/group rejected, `LABEL` without text and 41-char text rejected, invalid save changes nothing, valid save replaces size, placements, zones, and elements
- [x] 2.2 Add `FloorPlanController` (`GET /floor-plan`) and `FloorPlanAdminController` (`GET`/`PUT /admin/floor-plan`), both `@RequiresFeature(Feature.TABLES)`. Verify with MockMvc tests: waiter reads the plan without inactive tables, admin sees inactive ones with `active: false`, renamed group and renumbered table show new values, deleted group's tables stay placed with `groupId` null, waiter PUT is 403, no session 401, tables off rejects all three
- [x] 2.3 Document the endpoints in OpenAPI and verify that `OpenApiTest` lists `/floor-plan` and `/admin/floor-plan`

## 3. App: models, API, and plan view

- [x] 3.1 Add `app/lib/floorplan/floor_plan_models.dart` and `floor_plan_api.dart` (read waiter plan, read/save admin plan). Verify with a unit test that a plan with tables, zones, and elements parses and that `save` sends the documented body
- [x] 3.2 Add the shared `FloorPlanView` (design D4) with group colors from `itemFillColors` by group id (design D3), keys `plan-table-<number>`, `plan-zone-<groupId>`, `plan-element-<index>`, fit-to-screen and zoom via `InteractiveViewer`. Verify with widget tests: tables show number and name, round vs rectangular shape, grouped table uses its group color and ungrouped the neutral color, zone shows the group name
- [x] 3.3 Add l10n strings (section name, List/Plan, editor labels, element kinds, hints, empty message, discard dialog) in all five `app_*.arb` files and regenerate. Verify with `l10n_smoke_test.dart` / `admin_l10n_test.dart` that no key is missing

## 4. App: waiter floor plan section (spec: floor-plan)

- [x] 4.1 Add the `floorplan` section in `HomeShell` after `items` while `tables` is on, loading `GET /floor-plan` with a refresh button and the empty message (design D6). Verify with widget tests using the fake backend: waiter sees placed active tables and zones, inactive table not shown, empty plan shows the message, tapping a table does nothing, section hidden while `tables` is off, refresh shows a changed plan
- [x] 4.2 Verify the phone layout: extend `phone_usability_test.dart` so the section has no overflow at 360 px / 130 % text and lands in "More" when the bar is full

## 5. App: admin plan editor (spec: floor-plan)

- [x] 5.1 Add the "List | Plan" switch to `TablesScreen` and the read-only plan with hint below 720 px (design D5). Verify with widget tests at 400 px (no edit controls, hint shown) and 1024 px (editor shown)
- [x] 5.2 Implement `FloorPlanDraft` (local copy: place, move, resize, reshape, remove tables; add/move/resize/remove zones and elements; plan size; dirty flag) with bounds clamping. Verify with unit tests for each operation and that the dirty flag resets after save/discard
- [x] 5.3 Build the editor UI: side panel with size fields, not-placed tables, group zones, and decoration as draggables; canvas drop with grid snap; select, drag to move, corner resize; properties panel with steppers, shape, text, and "Remove from plan"; inactive tables faded. Verify with widget tests at 1024 px: dragging table "12" onto the canvas places it and removes it from the not-placed list, changing shape to round, removing it lists it again, adding a bar counter with text, drawing the zone of "Terrace"
- [x] 5.4 Add Save/Discard and the unsaved-changes question on switching to "List" or leaving the section; show save field errors and highlight the item. Verify with widget tests: save sends one `PUT` with all changes, a server field error for a table keeps the draft and names the table, switching to "List" with changes asks and "Stay" keeps them
- [x] 5.5 Verify end to end with the fake backend: an admin places tables, a zone, and a wall and saves, then a waiter session opens "Floor plan" and sees the same layout

## 6. Integration

- [x] 6.1 Run the full backend test suite, `flutter analyze`, and `flutter test`, and verify that everything passes; check that `V29` is still the next free migration number
