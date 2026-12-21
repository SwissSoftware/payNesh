# Proposal

## Why

On phones, the bottom navigation bar shows a text label under each icon and under "More". The labels take vertical space from the content. They also break differently by language: German "Bestellung" wraps onto a second line, while English "Order" fits. An icon-only bar is more compact and looks the same in every language.

## What Changes

- On phones (narrower than 720 logical pixels), the bottom navigation bar shows only the icons of its destinations, including the "More" entry (`Icons.more_horiz`). It shows no text labels, whether a destination is selected or not.
- The bar becomes lower, so the section content above it gets more height. Each destination keeps a touch area of at least 48 × 48 pixels.
- Each destination keeps its localized name as a tooltip (long-press) and as its accessibility label, so screen readers still announce "Order", "Bestellung", "Mehr", etc.
- Unchanged: the wide-screen `NavigationRail` (with labels), the AppBar section title, the "More" bottom sheet with its labelled entries, and which sections appear in the bar.

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `phone-usability`: adds a requirement that the phone bottom navigation is icon-only, with tooltips and accessibility labels, a reduced height and unchanged touch targets.

## Impact

- `app/lib/home/home_shell.dart` — `_bottomBar()`: change the `NavigationBar` label behaviour and height. Its comment about wrapping labels needs an update.
- Tests that find phone destinations by their visible text inside `NavigationBar` (`app/test/settings_test.dart` "Customer" destination) must switch to tooltip, icon or key finders. Tests that use `Key('nav-more')` or count `NavigationDestination`s stay valid.
- No l10n, API or backend changes. The existing `homeMore` and section label strings are still used, now as tooltips and accessibility labels.
