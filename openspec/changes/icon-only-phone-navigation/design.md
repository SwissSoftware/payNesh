# Design

## Context

`HomeShell._bottomBar()` (`app/lib/home/home_shell.dart`) builds a Material 3 `NavigationBar` for screens under 720 px. Its default label behaviour is `alwaysShow` and its default height is 80 px. It shows up to three sections plus "More" (`Key('nav-more')`). There is no app-wide `NavigationBarTheme`. Requirements are in `specs/phone-usability/spec.md`.

## Goals / Non-Goals

**Goals:** icon-only phone bar, shorter bar, accessible names kept.

**Non-Goals:** changing which sections go in the bar or into "More", the `_maxBarItems` limit, the `NavigationRail`, the "More" sheet, or icons.

## Decisions

### D1: Use `NavigationDestinationLabelBehavior.alwaysHide`
Set `labelBehavior: NavigationDestinationLabelBehavior.alwaysHide` on the `NavigationBar` and keep passing `label:` to each `NavigationDestination`. Flutter uses `label` as the default tooltip and semantics label, so tooltips and screen-reader names come for free with no l10n changes.
- *Alternative:* pass an empty `label` and set `tooltip` by hand. Rejected because it duplicates strings and risks empty semantics.
- *Alternative:* `onlyShowSelected`. Rejected because the selected label would still wrap in German, and the user asked for no text at all.

### D2: Bar height 64 px
Set `height: 64` locally on this `NavigationBar`, not through a theme, because there is only one call site. With labels hidden the icon sits centred. 64 px gives 16 px back to the content and stays well above the 48 px touch-target minimum (spec *Minimum touch target on phones*). The system navigation inset is still added by the `Scaffold`/`NavigationBar` safe area, as today.
- *Alternative:* 56 px. Possible, but it makes the selection indicator pill feel cramped. 64 px is the safer visual default and is easy to tune later.

### D3: Tests find destinations by tooltip or key, not visible text
Hidden labels may still be in the widget tree, so neither `find.text` presence nor its absence is a reliable check. Tests should:
- tap phone destinations with `find.byTooltip('Customer')` (scoped to `NavigationBar`) or with the icon;
- check "no visible label" by asserting the bar's `labelBehavior == alwaysHide`, plus a height check (`< 80`, destination hit area ≥ 48 × 48).

## Risks / Trade-offs

- [Icons alone may be less obvious for new staff] → The AppBar title already shows the current section name, and long-press shows the tooltip.
- [Existing test in `settings_test.dart` finds "Customer" by text in `NavigationBar`] → Switch it to `find.byTooltip` (task 2.1).
