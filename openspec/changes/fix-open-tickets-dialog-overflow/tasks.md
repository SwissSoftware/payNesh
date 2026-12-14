## 1. Fix the dialog layout

- [x] 1.1 In `_OpenTicketsDialogState.build` (`app/lib/admin/printers_screen.dart`), wrap the content `Column` in a `SingleChildScrollView` inside the existing `SizedBox(width: 420)` (design D1)
- [x] 1.2 Set `isExpanded: true` on the "Redirect to" `DropdownButtonFormField<int>` and render each item label with `maxLines: 1, overflow: TextOverflow.ellipsis` (design D2)
- [x] 1.3 Keep all `printer-open-tickets*` keys unchanged (design D3)

## 2. Tests

- [x] 2.1 In `app/test/printing_test.dart`, add a widget test: view 360 × 640, text scale 1.3, admin deletes a printer with 5 open tickets while a USB target with a long name ("Kitchen downstairs main counter") is active; assert `tester.takeException()` is null, the Cancel/Discard/Redirect buttons are hit-testable, and the last explanation text can be scrolled into view with `ensureVisible`
- [x] 2.2 In the same test, pick the long-named target from the dropdown and tap Redirect; assert the redirect request goes to that printer
- [x] 2.3 Run `flutter test test/printing_test.dart` and `flutter analyze` in `app/`; the existing open-tickets tests must still pass

## 3. Manual check

- [ ] 3.1 On the Android phone from the screenshot, delete a printer with open tickets and confirm no overflow stripes and that the buttons don't overlap text
