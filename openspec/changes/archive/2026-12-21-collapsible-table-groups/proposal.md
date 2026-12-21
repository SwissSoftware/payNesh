# Proposal

## Why

The admin Tables screen lists every table under its group, all groups always open. With many groups, for example several rows, a terrace and rooms, the admin has to scroll through every table to reach the group they want to edit, and cannot see all groups at a glance.

## What Changes

- Each group section on the admin Tables screen, including "No group", can be collapsed and expanded with a chevron in its header. A collapsed section shows only its header with the table count; its tables are hidden.
- The toolbar gets one button that collapses all sections, or expands all when all are collapsed.
- Collapsed sections are remembered on the device per logged-in user, so the screen opens the way the admin left it. New groups start expanded.
- In selection mode the group checkbox still selects all tables of a collapsed group, and the selected count includes them.
- Group actions in the header (rename, move up/down, delete) work the same whether the section is collapsed or not. Moving a collapsed group keeps it collapsed.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
- `table-management`: new requirements for collapsing sections of the admin table list, collapse/expand all, the collapsed state remembered on the device, and selecting tables of a collapsed group. The existing "Admin table list grouped by group" requirement stays as it is.

## Impact

- **App only** (`app/lib/admin/tables_screen.dart`): chevron in `_sectionHeader`, hidden table tiles for collapsed sections, toolbar button. A small prefs class next to `TableGroupPrefs` (`shared_preferences`, already a dependency) stores the collapsed group ids per user; `HomeShell` passes it in.
- **l10n**: new strings for collapse/expand tooltips and the toolbar button in all five languages (`app_*.arb`).
- **Backend**: no change. The waiter order screen does not change.
- **Out of scope**: collapsing on the waiter side, syncing the collapsed state across devices, drag-and-drop between sections.
