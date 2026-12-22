# Design

## Context

- `HomeShell` (`app/lib/home/home_shell.dart`) builds the top bar title in `_title(label)`: `PayneshLogo.compact()` (28 px mark, below 400 px width only the mark), 12 px gap, then the section title with ellipsis. `_loading()` shows only `PayneshLogo.compact()` while the settings are unknown.
- `HomeShell` owns a `SettingsController` and rebuilds through a `ListenableBuilder` on it. `AppSettings.logoUrl` (`/logos/<hash>.png` or null) is already loaded for every role through `GET /settings`. The settings screen calls `controller.update(saved)` after upload, replace and remove, and the shell reloads the settings on `AppLifecycleState.resumed`. So the update requirements need no new data flow.
- `/logos/<ref>` is public, served as PNG with a content-hash name and `Cache-Control: immutable`. The stored file keeps colour and transparency, and its longer edge is at most 1200 px.
- The settings screen already shows the logo with `Image.network(api.resolve(url))`. The same pattern works here.

## Goals / Non-Goals

**Goals:**
- One small, self-contained widget for the business logo that the top bar can drop in, with the size limits, error handling and semantics from the spec.

**Non-Goals:**
- No new caching layer, offline storage or preloading of the logo. Flutter's image cache and the immutable HTTP caching are enough.
- No change to `PayneshLogo`, the login, business-code or startup screens, or any backend/API code.
- No backdrop or colour adjustment for logos that look poor on the app bar colour. The app has only a light theme today.

## Decisions

**D1 – New `BusinessLogo` widget in `app/lib/branding/business_logo.dart`.**
It takes the resolved URL, the business name and a height. It renders `Image.network` inside a `ConstrainedBox` (`maxHeight` = height, `maxWidth` depends on the screen width, see D2) with `BoxFit.contain`. Key `business-logo`.
*Alternative:* add a business-logo slot to `PayneshLogo`. Rejected: `PayneshLogo` is the product identity with its own semantics (announced once as "PayNesh POS"). Mixing the two would break that and blur the "product vs. business logo" separation that the spec requires.

**D2 – Size: same height as the PayNesh mark (28 px), width capped by screen width.**
`maxWidth` is 120 px from the 400 px breakpoint up (`PayneshLogo.compactBreakpoint`) and 64 px below it. Because the PayNesh logo already drops its wordmark below 400 px, a 360 px phone has: 28 px mark + 12 px gap + ≤64 px logo + 12 px gap, then the title, the user name and the logout button. The title is `Flexible` with ellipsis, so it gives way first.
*Alternative:* hide the business logo on phones. Rejected: phones are the main device for waiters, and they are the people the feature is for.

**D3 – Failure and loading show nothing.**
`errorBuilder` returns `SizedBox.shrink()`, unlike the settings preview's broken-image icon, because the top bar is not a place to report errors. `frameBuilder` also returns `SizedBox.shrink()` until the first frame has loaded, so there is no empty gap while it loads. The gap between PayNesh logo and business logo belongs to `BusinessLogo` (leading padding), so a hidden logo leaves no extra space.

**D4 – Wiring in `HomeShell._title`.**
`_title` receives the current `AppSettings`. When `logoUrl != null`, it inserts `BusinessLogo(url: _settings.api.resolve(logoUrl), businessName: settings.businessName)` between `PayneshLogo.compact()` and the title. `_loading()` stays unchanged (spec: "Settings still loading"). Because the URL contains the content hash, a replaced logo is a new URL and `Image.network` loads it, with no cache busting needed.

**D5 – Semantics via a new l10n string.**
`BusinessLogo` wraps the image in `Semantics(label: …, image: true)` + `ExcludeSemantics`. The label comes from a new ARB key `homeBusinessLogoLabel(name)`: "Logo {name}" (de), "{name} logo" (en), "Logo {name}" (fr/it/es: "Logo de {name}" / "Logo di {name}" / "Logo de {name}"). When `businessName` is empty there is a plain fallback key `homeBusinessLogo` ("Firmenlogo" / "Business logo" / "Logo de l'entreprise" / "Logo aziendale" / "Logo de la empresa"). Strings are added to all five `app_*.arb` files and the localizations regenerated with `flutter gen-l10n`.

## Risks / Trade-offs

- [Very wide or very tall logos look small at 28 px height / 64 px width] → Accepted. The spec asks for no distortion and for the controls to stay visible, not for a minimum size. Admins can upload a more compact logo.
- [Logos with white artwork on a transparent background are invisible on the light app bar] → Accepted for now (Non-Goals). A backdrop can be added later without changing the spec.
- [Widget tests cannot load network images (the test HTTP client returns 400)] → Tests check that the `business-logo` widget is present with the expected URL and semantics label, and that a failed load shows no broken-image icon. Image rendering itself is checked manually on a device.
- [Other devices see a changed logo only after the next settings load] → Same behaviour as feature and mode changes today, and documented in the spec.

## Migration Plan

App-only change. Ship with the next app build. Rollback means reverting the app commit. No data or API migration.
