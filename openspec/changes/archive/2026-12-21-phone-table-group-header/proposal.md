# Proposal

## Why

On phones, each group header on the admin Tables screen has up to four icon buttons on the right: collapse, move up, move down, and delete. That leaves too little width for the title, so the table count ("2 tables", "2 Tische") wraps onto several lines and the header gets tall and hard to read.

## What Changes

- On phones (narrower than 720 px), a section header on the admin Tables screen shows the table count on the same line as the group name, right next to it, instead of as a subtitle below.
- On phones, the header's buttons (collapse/expand, move up, move down, delete) move to a row below the name instead of the right edge. This applies to every section, including "No group" and selection mode, which only have the collapse button. The collapse button is then always in the same place.
- A long group name is cut off with an ellipsis so the count stays visible next to it.
- Tapping the header works as before: it renames the group, or selects its tables in selection mode.
- Tablets and desktops keep the current layout.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
- `table-management`: new requirement for the layout of a section header in the admin table list on phones: the count next to the name, the actions below it.

## Impact

- **App only:** `_sectionHeader` in `app/lib/admin/tables_screen.dart` gets a phone layout (`isPhone` from `app/lib/ui/phone_theme.dart`). No new l10n strings: the existing `adminTablesCount` text is reused.
- **Depends on `collapsible-table-groups`:** that change adds the collapse button and its spec requirements, and adds the Tables screen to `phone_usability_test.dart`. Implement and archive it first.
- **Tests:** `app/test/tables_test.dart` (phone layout) and `app/test/phone_usability_test.dart`.
- **Backend:** no change.
- **Out of scope:** the toolbar above the list (Select, QR codes, Collapse all, Add group), whose labels also wrap on phones. That question is still open in `collapsible-table-groups`, task 2.5. The table rows and the waiter screens are also out of scope.
