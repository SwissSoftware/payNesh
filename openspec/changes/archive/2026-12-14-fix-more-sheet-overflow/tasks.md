# Tasks

## 1. Reproduce in a widget test

- [x] 1.1 In the "More" navigation group of `app/test/orders_test.dart`, add a test that starts as admin with salon settings (the same setup as the existing salon test near line 1588) at 390 × 800, with `tester.view.padding` and `viewPadding` bottom set to 48. The test opens "More", asserts that the bottom of the "Settings" tile is at or above `800 − 48`, and asserts `tester.takeException()` is null. Verify that the test fails on the current code. (The test uses a text scale of 1.5. At scale 1, flutter_test tiles are 48 px, and the sheet fits under the 9/16 cap, so the test would pass on the old code. Phone fonts make the tiles taller.)
- [x] 1.2 Add a second test at 360 × 640 with the same inset. It scrolls the sheet until "Settings" is visible, checks that the tile is above the inset, taps it, and expects "Settings" in the AppBar. Verify that the test fails on the current code.

## 2. Fix the "More" sheet

- [x] 2.1 In `_showMore` in `app/lib/home/home_shell.dart`, pass `isScrollControlled: true` and `useSafeArea: true`. Replace the `SafeArea(Column(...))` with `Column(mainAxisSize: min)` → `Flexible` → `ListView(shrinkWrap: true, padding: EdgeInsets.only(bottom: MediaQuery.viewPaddingOf(context).bottom))`, as in design decisions 1–3. Verify that the tests from 1.1 and 1.2 now pass.
- [x] 2.2 Check that the existing test "admins reach the admin sections through More" and the waiter bottom-bar test still pass, and that a short "More" list does not scroll. Verify with `flutter test test/orders_test.dart`.

## 3. Integration checks

- [x] 3.1 Run `flutter analyze` and the full `flutter test` in `app/`, and verify both are clean.
- [x] 3.2 On the Android phone from `overflowSalonMode.jpeg`, open "More" in salon mode with three-button navigation and with gesture navigation. Verify that every entry up to "Settings" sits above the system bar and can be tapped, and that the drag handle stays below the status bar.

## Workflow follow-up

- Remove `openspec/changes/overflowSalonMode.jpeg` from the changes folder, or move it into this change folder, before archiving.
- Archive the change after review.
