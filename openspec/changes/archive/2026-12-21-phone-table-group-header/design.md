# Design

## Context

See proposal.md for why. Current state, after `collapsible-table-groups`:

- `_sectionHeader` in `app/lib/admin/tables_screen.dart` builds a `ListTile` with key `group-<id>`. It has a leading folder icon (or a tristate checkbox `group-check-<id>` in selection mode), the name as title, `adminTablesCount` as subtitle, and as trailing either the chevron alone ("No group", selection mode) or a `Row` with chevron, up, down, delete (`group-collapse-<id>`, `group-up-<id>`, `group-down-<id>`, `group-delete-<id>`).
- Phone sizing comes from `isPhone(context)` (< 720 px) in `app/lib/ui/phone_theme.dart`. On phones, 48 px icon buttons and larger text leave the title only ~100 px at 360 px width.
- Tests find headers by these keys, and `sectionOf` in `tables_test.dart` finds a table's section by the `ListTile` key `group-<id>`.

## Goals / Non-Goals

**Goals:**
- Keep all existing keys and tap behavior, so existing tests and the selection logic stay unchanged.

**Non-Goals:**
- No change to the toolbar, the table rows, or the tablet layout.
- No overflow menu: the four actions stay one tap away.

## Decisions

### D1: Phone header = `ListTile` without trailing + an action row below
On phones, `_sectionHeader` returns a `Column` with:
1. The `ListTile` (same key `group-<id>`, same leading and `onTap`). No subtitle and no trailing. The title is a `Row`: the name in a `Flexible` `Text` (`maxLines: 1`, `TextOverflow.ellipsis`), a small gap, then the count `Text` (key `group-count-<id>`, `maxLines: 1`, `softWrap: false`, secondary color).
2. A `Padding` with the same left inset as the title text, and in it a `Row` of the existing `IconButton`s (chevron, then up/down/delete for groups outside selection mode).

The header and the action row stay together as one list entry, so the order of list children (header, then tables) does not change.

*Why:* keeping the `ListTile` and its key means `sectionOf`, the checkbox, and tap-to-rename work as they do now. Putting the actions outside the `ListTile` avoids `isThreeLine` / subtitle height rules and keeps the buttons at 48 px.
*Alternative:* actions as the `ListTile` subtitle. Rejected: a tap between the buttons would trigger the tile's `onTap` (rename), against the phone-usability rule "Spacing between adjacent controls on phones".

### D2: Chevron below the name in every section
On phones the chevron is in the action row also for "No group" and in selection mode, where it is the only button. One place for the chevron is easier to find than switching between right edge and below.
*Alternative:* keep a single chevron on the right. Rejected for consistency. The cost is one extra row for "No group" and in selection mode.

### D3: The count text is not truncated
Only the name gets `Flexible` and ellipsis. The count is short ("12 tables", "12 tavoli") and always gets its natural width.

## Risks / Trade-offs

- [Headers get taller on phones: two rows instead of one row with a wrapped count] → the result is still shorter than now, where the count wraps to 3+ lines. Verified in the phone usability test.
- [Depends on `collapsible-table-groups` (chevron key, tests)] → implement after that change. Tasks reference its keys.
