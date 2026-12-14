# Proposal

## Why

On an Android phone in salon mode, an admin who taps "More" in the bottom bar gets a menu sheet whose last items ("Staff", "Settings") are drawn behind the Android system navigation bar and cannot be tapped (see `openspec/changes/overflowSalonMode.jpeg`). Salon mode puts seven sections into "More" (Invoices, Services, Report, Services setup, Printers, Staff, Settings). Together with the 48-pixel phone rows and the drag handle, that list is taller than the sheet allows. The sheet does not scroll, so the list runs past the bottom edge.

## What Changes

- The "More" sheet keeps all of its entries above the system navigation bar (gesture bar or three-button bar) and below the status bar.
- When the entries do not fit the available height, the sheet grows up to the available height, and the list scrolls inside the sheet. No entry is cut off or hidden behind a system bar.
- When the entries fit, the sheet stays as compact as it is today.
- No change to which sections appear in "More", their order, or the wide-screen navigation rail.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `phone-usability`: adds a requirement that phone menus and sheets stay within the area left free by the system bars, so every entry stays visible and tappable.

## Impact

- `app/lib/home/home_shell.dart`: `_showMore` (the modal bottom sheet for "More").
- `app/test/orders_test.dart` (the "More" navigation tests) or a new widget test: a phone-height test with a bottom system inset and salon sections.
- No backend, API, or data changes.
