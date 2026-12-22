# Tasks

## 1. Localization

- [x] 1.1 Add `homeBusinessLogoLabel` (placeholder `name`) and `homeBusinessLogo` to all five `app/lib/l10n/app_*.arb` files with the texts from design D5, then run `flutter gen-l10n`. Verify that `app_localizations*.dart` contain both getters and that `l10n_smoke_test.dart` passes.

## 2. Business logo widget

- [x] 2.1 Create `app/lib/branding/business_logo.dart` with `BusinessLogo(url, businessName, height = 28)`: leading 12 px gap, `ConstrainedBox` with `maxHeight` = height and `maxWidth` 120 px from `PayneshLogo.compactBreakpoint` and 64 px below it, `Image.network` with `BoxFit.contain`, `frameBuilder`/`errorBuilder` that collapse to `SizedBox.shrink()` until loaded or on error, and `Semantics(label, image: true)` + `ExcludeSemantics` using the D5 strings, key `business-logo` (design D1–D3, D5). Verify with widget tests in `app/test/branding_test.dart`: the image has the given URL and constraints at 1024 px and 360 px width, the semantics label is "Logo Restaurant Bären" in German and the fallback without a name, and a failed load shows no `Icons.broken_image` and throws no exception.

## 3. Top bar wiring

- [x] 3.1 In `app/lib/home/home_shell.dart`, pass the current `AppSettings` to `_title` and insert `BusinessLogo(url: _settings.api.resolve(logoUrl), businessName: settings.businessName)` between `PayneshLogo.compact()` and the section title when `logoUrl != null`. Leave `_loading()` unchanged (design D4). Add a `logoUrl` option to the fake backend's settings in `app/test/support/fake_backend.dart` if it is missing. Verify with widget tests for the spec scenarios "Business with an uploaded logo" (waiter on Orders: order PayNesh logo → business logo → title), "Station role", "Business without a logo" (no `business-logo` key), "Wide logo on a phone" (360 px: `app-logo`, `current-user` and `logout` visible, no overflow exception) and "Settings still loading".
- [x] 3.2 Verify the update requirement with widget tests: an admin uploads and then removes the logo in the settings screen and the top bar shows and then hides `business-logo` without a reload, and a waiter's top bar shows a changed `logoUrl` after `AppLifecycleState.resumed`.
- [x] 3.3 Verify the screen-reader scenario on the home screen: with a logo and German language, `find.bySemanticsLabel('PayNesh POS')` and `find.bySemanticsLabel('Logo Restaurant Bären')` each find exactly one widget.

## 4. Integration check

- [x] 4.1 Run `flutter analyze` and the full `flutter test` in `app/`. Both must be clean and green, including the existing `branding_test.dart`, `phone_usability_test.dart` and `settings_test.dart`.
- [ ] 4.2 Manual check in the browser build (or on a phone): upload a colour PNG logo as admin, confirm that it appears sharp next to the PayNesh logo at about 1024 px and 360 px width, and that removing it restores the previous top bar.

## Workflow follow-up

- Archive the change after review, so the `app-branding` delta is merged into `openspec/specs/app-branding/spec.md`.
