# Design

## Context

See proposal.md for why. In `app/lib/admin/tables_screen.dart`:

- `_toolbar()` is a `Row` (`spaceBetween`). In selection mode its only child is `Padding(Text(adminTablesSelectHint))`, which is not `Flexible`, so the text cannot wrap (line ~467).
- `_selectionBar()` is a `Row`: `Expanded(Text(adminTablesSelected))` (key `tables-selected-count`), `TextButton` Cancel (`table-select-cancel`), `SizedBox(8)`, `FilledButton.icon` Delete (`table-delete-selected`). With the phone theme's 16 px labels at 130 %, the two buttons are wider than 360 − 32 px (line ~534).
- `isPhone(context)` (< 720 px) comes from `app/lib/ui/phone_theme.dart`.

## Goals / Non-Goals

**Goals:**
- No overflow at 360 px, 130 % text, en and fr (the longest language).
- Keep all keys, so existing tests keep working.

**Non-Goals:**
- No change to the toolbar outside selection mode or to the tablet layout.

## Decisions

### D1: Hint text in `Expanded`
In selection mode, wrap the hint's `Padding` in `Expanded` so the text wraps onto as many lines as it needs. This is the same on every screen size; on tablets the text fits on one line anyway.

### D2: Cancel as an icon button on phones
On phones, `table-select-cancel` becomes an `IconButton(Icons.close, tooltip: commonCancel)` (48 px). On larger screens it stays the `TextButton`. The delete button keeps its label, because it is the main action and shows the count. The count text in `Expanded` may wrap onto a second line.

*Estimate for fr at 130 %:* "Supprimer 3" ≈ 185 px + ✕ 48 px + 8 px gap leaves ≈ 85 px of the 328 px for "3 sélectionnées", which wraps onto 2 lines. Verified in the phone usability test.
*Alternative:* move the buttons below the count (`Wrap`/`Column`). Rejected: a taller bar hides more of the list, and the ✕ for leaving a mode is a familiar pattern.
*Alternative:* make delete icon-only. Rejected: deleting needs a clear label with the count.

## Risks / Trade-offs

- [The ✕ is less explicit than "Cancel"] → tooltip and semantics label "Cancel" (the labelled tap target guideline checks it); the confirmation dialog still protects against deleting by mistake.
- [Existing tests tap `table-select-cancel` by key] → the key stays the same, so they keep working.
