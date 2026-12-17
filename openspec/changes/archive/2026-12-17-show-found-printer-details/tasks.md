# Tasks

## 1. Search result rows

- [x] 1.1 In `_SearchDialogState._row` (`app/lib/admin/printers_screen.dart`), move `action` from `trailing` into a start-aligned `Column` in `subtitle`, below the status text with 8 px spacing and only when there is an action; set `titleAlignment` to top and keep all keys (design D1–D4). Verify that the existing `search` tests pass with `flutter test test/printing_test.dart` in `app/`
- [x] 1.2 In the `search` group of `app/test/printing_test.dart`, add a widget test at 390 px and default text size with two ready printers (one is 192.168.1.133) and one with ePOS-Print off: the address is on one line, each "Add" / "Open setup" button starts below its printer's status text and ends above the next printer, and tapping the second "Add" opens the form with the second address. Verify that the test passes, and that it fails with the old `trailing` layout
- [x] 1.3 Add a widget test at 360 px and text scale 1.3 with a ready printer that has a hint: "Add" is below the hint and `tester.takeException()` is null. Verify that the test passes
- [x] 1.4 Add a widget test at 1280 px with a ready and an already added printer: "Add" is below the ready printer's status, and the added printer has no button. Verify that the test passes

## 2. Integration checks

- [x] 2.1 Run `flutter analyze` and `flutter test` in `app/` and verify that both finish without errors
- [x] 2.2 On the Android phone from the screenshot, with its current text size, search for printers and verify that the address and state are readable with "Hinzufügen" below them
