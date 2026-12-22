# Tasks

Prerequisite: `collapsible-table-groups` is implemented (collapse button `group-collapse-<id>`, phone usability test for the Tables screen).

## 1. Phone layout of the section header (spec: table-management)

- [x] 1.1 In `_sectionHeader` (`app/lib/admin/tables_screen.dart`), build the phone layout when `isPhone(context)` (design D1–D3): the count `group-count-<id>` in the title row after the name (name ellipsized, count not wrapped), with no subtitle and no trailing, and the action row with chevron, up, down, delete below. Keep the current layout on larger screens. Verify by running the existing `tables_test.dart` unchanged (tablet size) and passing
- [xa] 1.2 Add phone widget tests to `tables_test.dart` (`pumpPhone` 360 px, 130 % text): "2 tables" is one line and vertically centered with "Terrace", to its right; the chevron/up/down/delete buttons are below the name; "No group" and selection mode show the chevron below the name; a long name ("Terrace by the lake, south side") is ellipsized and the count is fully visible; tapping the name opens the rename dialog; collapsing and moving still work on a phone. Also add one test at 1280 px checking that the count is still below the name and the buttons are on the right

## 2. Phone usability

- [x] 2.1 Extend the Tables screen test in `phone_usability_test.dart` (en/fr, 360/390 px, 100/130 % text): no overflow, 48 px targets, labelled targets, and the header count of "Terrace" is a single line. Verify the test passes

## 3. Integration

- [x] 3.1 Run `flutter analyze` and `flutter test` in `app/` and verify everything passes
