# Design

## Context

See proposal.md for the motivation. `_SearchDialogState._row` in `app/lib/admin/printers_screen.dart` builds each result as a `ListTile` with the action button as `trailing`. A `ListTile` gives `trailing` its natural width first and leaves the rest to the text. Inside a dialog on a phone, and with enlarged system text, almost nothing is left. The dialog already scrolls (`scrollable: true`), so taller rows are fine.

## Goals / Non-Goals

**Goals:**
- Fix the layout in the one place that builds the rows, for both actions.

**Non-Goals:**
- Changing the `ListTile` rows on the Printers screen.

## Decisions

### D1: Put the action inside the subtitle

`subtitle` becomes a start-aligned `Column` with the existing status `Text` and, when there is an action, the button below it with 8 px spacing; `trailing` is removed. The button then lines up with the address and state, and belongs visibly to its printer. The configured-printer rows on the same screen already use a `Column` as subtitle.

Alternatives: a `Padding` with the button after the `ListTile` needs a hard-coded indent to line up with the text. Shrinking the button to an icon keeps it beside the text and is not what was asked for.

### D2: Same layout at every width

The dialog is at most 480 px wide, even on a desktop, so a breakpoint would add a second layout for little gain. It would also miss enlarged text on wider screens.

### D3: Align the icon to the top

Set `titleAlignment: ListTileTitleAlignment.top`, so the printer icon stays next to the address and is not centred against the taller row.

### D4: Keep the keys

`printer-found-*`, `printer-found-status-*`, `printer-found-add-*` and `printer-found-setup-*` stay on the same widgets, so existing tests keep working.

## Risks / Trade-offs

- [Rows are taller, so fewer printers fit without scrolling] → The dialog scrolls, and installations have few printers.
- [Widget tests use a font with wider glyphs than the phone] → Check "address on one line" only at 390 px and default text size, where it also fits in the test font; check the enlarged text by position and absence of overflow.
