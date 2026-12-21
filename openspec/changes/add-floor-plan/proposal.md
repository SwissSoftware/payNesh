# Proposal

## Why

Tables and table groups exist only as lists. New or temporary waiters do not know where table "14" or the group "Terrace" is in the room, and have to ask. A floor plan of the whole venue, set up once by the admin, lets every waiter look up where a table is.

## What Changes

- **Floor plan for the whole venue (one plan).** The admin sets its size as a grid and places on it:
  - **Tables**: drag from the list of tables not yet placed onto the grid, move, resize, choose the shape (round or rectangular), or remove from the plan. Positions snap to the grid.
  - **Group zones**: one optional rectangle per table group, labeled with the group name and drawn in the group's color, so the plan shows which area is "Terrace" or "Row 1". Tables are shown in the color of their group.
  - **Decoration**: walls, bar counter, entrance, and free text labels, to help orientation.
- The admin edits the plan on a new "Plan" view of the admin Tables screen (switch "List | Plan") and saves all changes with one Save. Editing needs a screen at least 720 px wide (tablet or computer); on phones the admin sees the plan read-only with a hint.
- **Waiters get a new section "Floor plan"** (read-only, for orientation). It shows the active placed tables with number and name, the group zones, and the decoration, and can be zoomed and moved. Tables cannot be tapped yet; taking an order still works through the existing table chips.
- Placing a table does not change its group. The group is still set in the table form; the plan only shows it.
- Deleting or deactivating a table, or deleting a group, removes it from the waiter's plan; tables keep their place while inactive and come back when reactivated.
- The plan follows the `tables` feature: hidden and its endpoints blocked while `tables` is off.

## Capabilities

### New Capabilities
- `floor-plan`: the venue floor plan: admin layout of tables, group zones, and decoration on a grid, and the read-only plan for waiters.

### Modified Capabilities
<!-- none: table and group management stay as they are; the plan only reads them. -->

## Impact

- **Backend** (`backend/src/main/java/ch/paynesh/pos/table/` or a new `floorplan` package): migration `V29__floor_plan.sql` (plan size, placement columns on `dining_table` and `table_group`, new `floor_plan_element` table), `GET /floor-plan` for waiters and admins, `GET` / `PUT /admin/floor-plan` for the admin. Orders, tickets, and export do not change.
- **App** (`app/lib/`): new floor plan models, API, a shared plan painter, the admin editor in the Tables screen, the waiter "Floor plan" section in `HomeShell`, l10n strings in all five languages.
- **Compatibility**: existing installations start with an empty plan; existing endpoints are unchanged. Older app builds ignore the new endpoints.
- **Out of scope** (possible later): tapping a table on the plan to take an order or see its open orders, several plans or floors, free rotation, images as background, plan for guests (self-ordering).
