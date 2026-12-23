# Proposal

## Why

Admins can upload a company logo, but today it only appears on receipts and tickets. The app itself only shows the PayNesh POS logo, so staff working in the app never see the business they work for. If a business has uploaded a logo, it should also appear in the app, next to the PayNesh logo.

## What Changes

- The home screen's top bar shows the uploaded business logo next to the compact PayNesh POS logo, for every role (admin, waiter, station), on every section.
- If no logo is uploaded, or it cannot be loaded, the top bar looks the same as today.
Admins can upload a company logo, but today it only appears on receipts and tickets. The app itself only shows the PayNesh POS logo, so staff working in the app never see the business they work for. If a business has uploaded a logo, it should also appear in the app's top bar. On phones the top bar is already tight, so with the logo added the user name has to go there.

## What Changes

- The home screen's top bar shows the uploaded business logo on the right, before the user name and the logout button, for every role (admin, waiter, station), on every section. The compact PayNesh POS logo stays on the left before the section title.
- The user name in the top bar is shown only in the wide layout (720 px and up, with the side navigation). In the phone layout (bottom navigation) it is hidden. Admins see "Logged in as <name>" at the very top of the settings. Waiters and stations have no settings section, so on a phone they no longer see their name. This is accepted.
- If no logo is uploaded, or it cannot be loaded, the top bar has no business logo (the user-name rule above still applies).
- After an admin uploads, replaces or removes the logo, the top bar on that device updates right away. Other devices pick up the change the next time they load the settings (app start or return to the app).
- The PayNesh POS logo stays in place and unchanged. The business logo is shown in addition to it, never instead of it.
- Out of scope: the login screen, the business-code screen and the session-restore screen keep showing only the PayNesh logo. No backend or API changes are needed, because `GET /settings` already returns `logoUrl` to every logged-in role and `/logos/*` is public.

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `app-branding`: new requirement for the business logo in the home top bar. The requirement "Product logo separate from business logo" changes: the business logo now also appears in the app next to the product logo, but it still never replaces it and the product logo is still never printed.

## Impact

- Flutter app: `app/lib/home/home_shell.dart` (top bar title), probably a new small widget in `app/lib/branding/` for the business logo, and l10n files (`app/lib/l10n/`, 5 languages) for the screen-reader label.
- Tests: `app/test/` widget tests for the home top bar (with and without a logo, narrow phone, failed load).
- `app-branding`: new requirements for the business logo in the home top bar and for the user name (top bar only on wide screens, settings for admins). The "Home screen" scenario of "Logo inside the app" no longer requires the user name on a 360 px phone. The requirement "Product logo separate from business logo" changes: the business logo now also appears in the app next to the product logo, but it still never replaces it and the product logo is still never printed.

## Impact

- Flutter app: `app/lib/home/home_shell.dart` (top bar title and actions), a new small widget in `app/lib/branding/` for the business logo, `app/lib/settings/settings_screen.dart` ("Logged in as" row), and l10n files (`app/lib/l10n/`, 5 languages) for the screen-reader label and the "Logged in as" text.
- Tests: `app/test/` widget tests for the home top bar (with and without a logo, wide screen and narrow phone, failed load) and the settings screen.
- Backend, API and printing: no changes.
