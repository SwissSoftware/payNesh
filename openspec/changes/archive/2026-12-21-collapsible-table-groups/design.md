# Design

## Context

See proposal.md for why. Current state:

- `TablesScreen` (`app/lib/admin/tables_screen.dart`) builds one flat `ListView`: `_toolbar()`, then `_sections()`, which emits `_sectionHeader(...)` followed by one `_tableTile` per table for each group in admin order, then "No group" if it has tables. The header is a `ListTile` with folder icon (or tristate checkbox in selection mode) and up/down/delete buttons.
- `TableGroupPrefs` (`app/lib/orders/table_group_prefs.dart`) already stores a per-user value in `shared_preferences` under `favoriteTableGroup.<userId>`; `HomeShell` builds it with `me.id`.
- `TablesScreen` is created in `HomeShell` with `TablesApi` and `selfOrdering`; tests in `app/test/tables_test.dart` create it directly.

## Goals / Non-Goals

**Goals:**
- Pure app change; no API or migration.
- Tests can inject an in-memory prefs store.

**Non-Goals:**
- No animation beyond what `ListView` rebuilds give; no `ExpansionTile` (see D2).

## Decisions

### D1: Collapsed state as a set of section keys in `shared_preferences`
A new `TablesAdminPrefs(userId)` stores a string list under `adminTables.collapsed.<userId>`. Entries are group ids as strings plus `none` for "No group". On load, ids of groups that no longer exist are ignored (and dropped on the next save). New groups are not in the set, so they start expanded.

*Why:* storing the collapsed (not the expanded) set makes "new groups start expanded" automatic. Same pattern and key style as `TableGroupPrefs`, so no new dependency.
*Alternative:* store on the server per user. Rejected: admins use one device in practice; same reasoning as the favorite group.

`TablesScreen` gets an optional `prefs` parameter; `HomeShell` passes `TablesAdminPrefs(me.id)`. Without prefs (old tests) the state lives only in the screen.

### D2: Chevron in the existing header, not `ExpansionTile`
`_sectionHeader` gets an `IconButton` with `expand_more` / `chevron_right` (key `group-collapse-<id>`, tooltip "Collapse"/"Expand") as first trailing item, before up/down/delete, and also in selection mode. `_sections()` skips the table tiles of collapsed sections. Tapping the header keeps its current behavior (rename for groups, select-all in selection mode).

*Why:* `ExpansionTile` brings its own tap handling and layout, which clashes with the tap-to-rename, checkbox, and trailing action buttons. A chevron keeps the existing keys and tests intact.

### D3: Collapse/expand all in the toolbar
A `TextButton.icon` (key `tables-collapse-all`) in `_toolbar()`, wrapped in `Flexible` like the others to fit 360 px at 130 % text. Label "Collapse all" unless every shown section is collapsed, then "Expand all". Hidden in selection mode and when there are no sections. It writes the whole set at once.

### D4: Selection works on collapsed sections
`_toggleAll` and `_sectionState` already work on the member list, independent of what is rendered, so the checkbox on a collapsed header selects its hidden tables. Only the rendering skips them. The bottom bar count is `_selected.length`, so it already includes them.

## Risks / Trade-offs

- [The phone toolbar gets a fourth button with self-ordering on] → all buttons are `Flexible`; verify at 360 px / 130 % text in the phone usability test. Use icon-only with tooltip on phones if labels overflow.
- [Prefs write fails] → the state stays in memory for the session; no error shown.
