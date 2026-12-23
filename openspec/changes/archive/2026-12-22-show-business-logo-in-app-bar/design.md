# Design

## Context

- `HomeShell` (`app/lib/home/home_shell.dart`) builds the top bar title in `_title(label)`: `PayneshLogo.compact()` (28 px mark, below 400 px width only the mark), 12 px gap, then the section title with ellipsis. `_loading()` shows only `PayneshLogo.compact()` while the settings are unknown.
- `HomeShell` owns a `SettingsController` and rebuilds through a `ListenableBuilder` on it. `AppSettings.logoUrl` (`/logos/<hash>.png` or null) is already loaded for every role through `GET /settings`. The settings screen calls `controller.update(saved)` after upload, replace and remove, and the shell reloads the settings on `AppLifecycleState.resumed`. So the update requirements need no new data flow.
- `/logos/<ref>` is public, served as PNG with a content-hash name and `Cache-Control: immutable`. The stored file keeps colour and transparency, and its longer edge is at most 1200 px.
- The settings screen already shows the logo with `Image.network(api.resolve(url))`. The same pattern works here.
- `HomeShell` (`app/lib/home/home_shell.dart`) builds the top bar title in `_title(label)`: `PayneshLogo.compact()` (28 px mark, below 400 px width only the mark), 12 px gap, then the section title with ellipsis. `_loading()` shows only `PayneshLogo.compact()` while the settings are unknown. The app bar `actions` hold the user name (`Text(me.displayName)`, key `current-user`) and the logout button. `_build` already computes `wide` (width ≥ 720) to choose between side navigation and bottom navigation.
- `HomeShell` owns a `SettingsController` and rebuilds through a `ListenableBuilder` on it. `AppSettings.logoUrl` (`/logos/<hash>.png` or null) is already loaded for every role through `GET /settings`. The settings screen calls `controller.update(saved)` after upload, replace and remove, and the shell reloads the settings on `AppLifecycleState.resumed`. So the update requirements need no new data flow.
- `/logos/<ref>` is public, served as PNG with a content-hash name and `Cache-Control: immutable`. The stored file keeps colour and transparency, and its longer edge is at most 1200 px.
- The settings screen already shows the logo with `Image.network(api.resolve(url))`. The same pattern works here.
- The settings section exists only for admins (`SettingsScreen(api:, controller:)`, built in `HomeShell._sections`). Waiters and stations have no settings screen.

## Goals / Non-Goals

**Goals:**
- One small, self-contained widget for the business logo that the top bar can drop in, with the size limits, error handling and semantics from the spec.
- A less crowded top bar on phones: business logo and logout button only, user name moved to the settings.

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
`maxWidth` is 120 px from the 400 px breakpoint up (`PayneshLogo.compactBreakpoint`) and 64 px below it. The logo sits in the app bar `actions`, which take their natural width, and the title takes the rest. Because the PayNesh logo already drops its wordmark below 400 px and the user name is hidden below 720 px (D4), a 360 px phone has: 28 px mark + 12 px gap + title on the left, and 12 px gap + ≤64 px logo + 48 px logout button on the right. The title is `Flexible` with ellipsis, so it gives way first.
*Alternative:* hide the business logo on phones. Rejected: phones are the main device for waiters, and they are the people the feature is for.

**D3 – Failure and loading show nothing.**
`errorBuilder` returns `SizedBox.shrink()`, unlike the settings preview's broken-image icon, because the top bar is not a place to report errors. `frameBuilder` also returns `SizedBox.shrink()` until the first frame has loaded, so there is no empty gap while it loads. The gap before the business logo belongs to `BusinessLogo` (leading padding), so a hidden logo leaves no extra space.

**D4 – Wiring in the `HomeShell` app bar.**
`_title` shows only `PayneshLogo.compact()`, the 12 px gap and the section title. The `actions` become, in this order: `BusinessLogo(url: _settings.api.resolve(logoUrl), businessName: settings.businessName)` when `logoUrl != null`, then `Text(me.displayName, key: current-user)` only when `wide`, then the logout button. A small gap (8 px) separates the name from the logout button. `wide` is the same ≥ 720 px value that switches to the side navigation, so "phone view" in the spec means the bottom-navigation layout. `_loading()` stays unchanged (spec: "Settings still loading"). Because the URL contains the content hash, a replaced logo is a new URL and `Image.network` loads it, with no cache busting needed.
*Alternative:* keep the logo between the PayNesh logo and the title (first version of this change). Rejected after review: with both logos and the name, the phone top bar was too crowded.

**D5 – Semantics via a new l10n string.**
`BusinessLogo` wraps the image in `Semantics(label: …, image: true)` + `ExcludeSemantics`. The label comes from a new ARB key `homeBusinessLogoLabel(name)`: "Logo {name}" (de), "{name} logo" (en), "Logo {name}" (fr/it/es: "Logo de {name}" / "Logo di {name}" / "Logo de {name}"). When `businessName` is empty there is a plain fallback key `homeBusinessLogo` ("Firmenlogo" / "Business logo" / "Logo de l'entreprise" / "Logo aziendale" / "Logo de la empresa"). Strings are added to all five `app_*.arb` files and the localizations regenerated with `flutter gen-l10n`.

**D6 – "Logged in as" at the top of the settings.**
`SettingsScreen` gets a required `currentUserName` parameter, passed from `HomeShell` as `me.displayName`. The first child of its `ListView` is a row (`ListTile` with `Icons.person`, key `settings-current-user`) with the text from the new ARB key `settingsLoggedInAs(name)`: "Angemeldet als {name}" (de), "Logged in as {name}" (en), "Connecté en tant que {name}" (fr), "Accesso come {name}" (it), "Sesión iniciada como {name}" (es). It is shown at every screen width, so the settings look the same everywhere.
*Alternative:* put the name in the logout button's tooltip, so waiters and stations could see it on phones too. Not done: not requested, and it can be added later without changing this design.

## Risks / Trade-offs

- [Very wide or very tall logos look small at 28 px height / 64 px width] → Accepted. The spec asks for no distortion and for the controls to stay visible, not for a minimum size. Admins can upload a more compact logo.
- [Logos with white artwork on a transparent background are invisible on the light app bar] → Accepted for now (Non-Goals). A backdrop can be added later without changing the spec.
- [Widget tests cannot load network images (the test HTTP client returns 400)] → Tests check that the `business-logo` widget is present with the expected URL and semantics label, and that a failed load shows no broken-image icon. Image rendering itself is checked manually on a device.
- [Waiters and stations on a phone no longer see their name anywhere, because they have no settings section] → Accepted by the product owner. They logged in themselves, and the wide layout still shows the name.
- [Tablets in portrait narrower than 720 px also hide the name] → Accepted. They use the phone layout with bottom navigation anyway.
- [Other devices see a changed logo only after the next settings load] → Same behaviour as feature and mode changes today, and documented in the spec.

## Migration Plan

App-only change. Ship with the next app build. Rollback means reverting the app commit. No data or API migration.
