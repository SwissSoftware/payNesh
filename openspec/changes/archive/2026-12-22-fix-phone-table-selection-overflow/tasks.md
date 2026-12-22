# Tasks

## 1. Selection mode fits on phones (spec: phone-usability)

- [x] 1.1 Wrap the selection hint in `_toolbar()` in `Expanded` (design D1). Verify: the test `"No group" and selection mode show the chevron below the name` in `tables_test.dart` no longer reports the 375 px overflow
- [x] 1.2 In `_selectionBar()`, on phones, show `table-select-cancel` as `IconButton(Icons.close, tooltip: commonCancel)`; keep the `TextButton` on larger screens (design D2). Verify: the test from 1.1 passes, and the existing selection tests in `tables_test.dart` (tablet size) pass unchanged
- [x] 1.3 Add a phone test to `tables_test.dart` (360 px, 130 % text): select 3 tables, then the cancel button has the tooltip "Cancel", and tapping it ends selection mode without deleting anything

## 2. Phone usability

- [x] 2.1 Extend the Tables screen test in `phone_usability_test.dart` (en/fr, 360/390 px, 100/130 % text): start selection mode, select all tables of "Terrace", and check no overflow, 48 px targets, labelled targets, and that the hint, count, cancel and delete buttons lie within the screen width. Verify the test passes

## 3. Integration

- [x] 3.1 Run `flutter analyze` and `flutter test` in `app/` and verify everything passes, including the test from `phone-table-group-header`
