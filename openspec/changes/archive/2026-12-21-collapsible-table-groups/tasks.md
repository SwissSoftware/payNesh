# Tasks

## 1. Collapsed state storage

- [x] 1.1 Add `TablesAdminPrefs(userId)` with `loadCollapsed()` / `saveCollapsed(Set<String>)` under `adminTables.collapsed.<userId>` (design D1). Verify with a unit test using `SharedPreferences.setMockInitialValues` that two user ids are stored separately and an empty set round-trips

## 2. Collapsible sections on the admin Tables screen (spec: table-management)

- [x] 2.1 Add the chevron button to each section header, including "No group" and in selection mode, and skip the table tiles of collapsed sections (design D2); add l10n strings (Collapse, Expand) in all five `app_*.arb` files and regenerate. Verify with widget tests in `tables_test.dart`: collapsing "Terrace" hides its tables and keeps the header with count, expanding shows them again, "No group" collapses, moving and renaming a collapsed group keep it collapsed
- [x] 2.2 Add the "Collapse all" / "Expand all" toolbar button (design D3) with l10n strings. Verify with widget tests: collapse all with one already collapsed collapses all, then the button reads "Expand all" and expands all
- [x] 2.3 Pass `TablesAdminPrefs(me.id)` from `HomeShell`, load the set on open, ignore unknown ids, save on every change (design D1). Verify with widget tests using a fake prefs: reopening the screen keeps "Terrace" collapsed, a new group appears expanded after "Collapse all", a second user id starts all expanded
- [x] 2.4 Verify selection on collapsed groups (design D4) with a widget test: ticking the checkbox of collapsed "Terrace" with 3 tables shows 3 selected, keeps it collapsed, and deleting calls `deleteMany` with the 3 ids
- [x] 2.5 Verify the toolbar fits on phones: extend `phone_usability_test.dart` (360 px, 130 % text, self-ordering on) and check there is no overflow on the Tables screen

## 3. Integration

- [x] 3.1 Run `flutter analyze` and `flutter test` in `app/` and verify everything passes
