# Tasks

## 1. Icon-only phone navigation bar

- [x] 1.1 In `app/lib/home/home_shell.dart` `_bottomBar()`, set `labelBehavior: NavigationDestinationLabelBehavior.alwaysHide` and `height: 64` on the `NavigationBar`. Keep `label:` on every destination, including `nav-more`, so it still serves as the tooltip and semantics label (design D1, D2). Update the doc comment above `_maxBarItems` so it no longer cites wrapping labels as the only reason. Verify with `flutter analyze` (no new warnings).
- [x] 1.2 Add widget tests in the `phone navigation` group of `app/test/orders_test.dart` (400 × 800, admin and waiter) covering the spec scenarios. Assert that the `NavigationBar` uses `alwaysHide` and is shorter than 80 px. Assert that `find.byTooltip('Order')` and `find.byTooltip('More')` exist and that tapping the "More" tooltip opens the sheet. Assert that each `NavigationDestination` has a hit area of at least 48 × 48 px. At 1280 px, assert that the `NavigationRail` still shows labels. Verify with `flutter test test/orders_test.dart`.
- [x] 1.3 Add a German-locale case (reuse the locale setup from `settings_test.dart`) asserting that the "Bestellung" destination is reachable via `find.byTooltip('Bestellung')` and the bar has `alwaysHide`. Verify that the test passes.

## 2. Adapt existing tests

- [x] 2.1 In `app/test/settings_test.dart`, the salon "Customer" phone test should find the destination via `find.descendant(of: find.byType(NavigationBar), matching: find.byTooltip('Customer'))` instead of `find.text` (design D3). Verify with `flutter test test/settings_test.dart`.
- [x] 2.2 Run the full suite (`cd app && flutter test`) and fix any other test that relied on visible bottom-bar labels. Verify that all tests pass, including `phone_usability_test.dart` and `printing_test.dart`, which use `Key('nav-more')`.

## 3. Manual check

- [x] 3.1 Run the app at 390 px width in German and English and confirm that the bar shows only icons, has no wrapped text, gives the content more height, and shows tooltips on long-press. Verify by screenshot.
