# Proposal

## Why

On phones, selection mode on the admin Tables screen overflows horizontally. At 360 px and 130 % text the hint "Tap tables or a group to select them" in the toolbar is 375 px too wide, because it cannot wrap. The bottom bar ("1 selected", Cancel, "Delete 1") is 48 px too wide. The test `"No group" and selection mode show the chevron below the name` in `app/test/tables_test.dart` (change `phone-table-group-header`) fails because of this, so `flutter test` is red.

## What Changes

- The selection hint in the toolbar wraps onto several lines instead of overflowing.
- On phones, the bottom bar in selection mode shows Cancel as an icon button (✕) with the tooltip "Cancel" instead of a text button. The selected count may wrap onto a second line. The delete button keeps its label ("Delete 3").
- Tablets and desktops keep their current layout.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
- `phone-usability`: the requirement "No horizontal overflow on phones" also covers the admin Tables screen, including selection mode.

## Impact

- **App only:** `_toolbar()` and `_selectionBar()` in `app/lib/admin/tables_screen.dart`. No new l10n strings: the tooltip reuses `commonCancel`.
- **Tests:** the failing test in `tables_test.dart` passes without changes. The Tables screen test in `phone_usability_test.dart` also checks selection mode.
- **Out of scope:**
  - The labels of the toolbar outside selection mode (Select, QR codes, Collapse all, Add group). They wrap onto several lines but do not overflow, and were accepted when `collapsible-table-groups` was archived.
  - The table rows and the other screens.
