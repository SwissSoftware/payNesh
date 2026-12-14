## Context

`_OpenTicketsDialog` (`app/lib/admin/printers_screen.dart`, ~line 1330) builds an `AlertDialog` whose `content` is `SizedBox(width: 420, child: Column(mainAxisSize: min, …))`. Two defects produce the screenshot:

1. **Bottom overflow (110 px)**: the `Column` is not scrollable. `AlertDialog` gives `content` only the height left after title and actions; on a phone with enlarged text the column is taller, so it overflows and paints under the actions.
2. **Right overflow (109 px)**: `DropdownButtonFormField<int>` is not `isExpanded`, so its selected-item row sizes to the widest item's intrinsic width (`'${p.name} · ${p.isUsb ? 'USB' : p.address}'`), which exceeds the ~300 px available on a phone.

## Goals / Non-Goals

**Goals:** no overflow on phones; all text reachable; action buttons always visible; tablet layout unchanged.

**Non-Goals:** redesigning the dialog, changing copy, changing redirect/discard logic, sweeping every other dialog in the app (others may follow the same pattern later).

## Decisions

- **D1 – Scroll the content**: wrap the `Column` in `SingleChildScrollView` (keep the `SizedBox(width: 420)` outside so the tablet width is unchanged). `AlertDialog` keeps `actions` outside the scrollable content, so buttons remain pinned. Alternative `AlertDialog(scrollable: true)` scrolls title and actions too, which would let buttons scroll off-screen – rejected.
- **D2 – Expand the dropdown**: set `isExpanded: true` on `DropdownButtonFormField<int>` and give each item `Text(…, overflow: TextOverflow.ellipsis, maxLines: 1)`. The open menu still lists full items (menu rows have their own width; ellipsis only applies if a row is wider than the screen).
- **D3 – Keep keys**: all existing `Key('printer-open-tickets-*')` stay so the current tests in `printing_test.dart` (~lines 1240–1420) keep working.

## Risks / Trade-offs

- With very little height the scroll area could be small → acceptable; the content is still reachable and buttons stay usable.
- `isExpanded` changes the field's width on tablets from intrinsic to full 420 px → visually it already spans the width via the `InputDecoration` underline, so the look is effectively the same.
