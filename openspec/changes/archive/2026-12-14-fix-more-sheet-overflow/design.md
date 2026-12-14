# Design

## Context

`HomeShell._showMore` (`app/lib/home/home_shell.dart`) opens a `showModalBottomSheet` with `showDragHandle: true`. The sheet's content is a `SafeArea` around a non-scrolling `Column(mainAxisSize: min)` of `ListTile`s.

- Without `isScrollControlled`, Flutter limits a modal bottom sheet to 9/16 of the screen height. On a phone 800 pixels high that is about 450 pixels.
- The phone theme sets `minTileHeight: 48` (`app/lib/ui/phone_theme.dart`). With the theme's text sizes, one tile is about 56 pixels or more. In salon mode, seven entries plus the drag handle (about 48 pixels) plus the bottom inset add up to more than 450 pixels.
- A `Column` that is too tall does not scroll. In release builds it paints past its bounds. So the last tiles end up in the `SafeArea` bottom padding and behind the system navigation bar, as the screenshot shows. Android 15 (targetSdk 35) runs apps edge to edge, so the sheet itself reaches the bottom of the screen.

The other sheets (`order_screen.dart`, `order_history_screen.dart`) already pass `useSafeArea: true` and contain scrollable content. The "More" sheet is the only one that has neither.

## Goals / Non-Goals

**Goals:**
- Every "More" entry is visible above the system navigation bar, or can be scrolled there.
- Keep the sheet compact when the entries fit.

**Non-Goals:**
- Changing which sections are in the bar or in "More" (`_maxBarItems` stays 4).
- Replacing the sheet with a drawer or a full-screen page.
- Auditing every other sheet or dialog. They already handle insets. They are only checked as part of the tasks.

## Decisions

1. **`isScrollControlled: true` + `useSafeArea: true`.** This removes the 9/16 cap. The sheet can then grow up to the free height below the status bar. `useSafeArea` keeps the top edge and drag handle out of the status bar. *Alternative:* keep the cap and only make the list scroll. Rejected: on a tall phone the list would scroll even though there is room on screen.
2. **Scrollable list sized to its content.** Replace the `Column` with `Flexible(child: ListView(shrinkWrap: true, ...))` inside a `Column(mainAxisSize: min)`. The sheet then grows with its entries and scrolls only when they exceed the available height. *Alternative:* `DraggableScrollableSheet`. Rejected: it adds snap and drag behavior that a short menu does not need.
3. **Bottom inset as list padding, not as a `SafeArea` around the list.** Set the `ListView` padding to `MediaQuery.viewPaddingOf(context).bottom`. The last entry can then scroll fully above the navigation bar, while the sheet background still reaches the screen edge. With a `SafeArea` around the list instead, a strip without background would sit below the list.
4. **Test with a simulated navigation bar.** The widget test sets `tester.view.padding`/`viewPadding` with bottom 48 at 390 × 800 and 360 × 640. It opens "More" with salon settings and checks two things: the bottom of the "Settings" tile is at or above `height − 48` (after `scrollUntilVisible` on the short screen), and `tester.takeException()` is null. This reproduces the screenshot without a device. The 390 × 800 test runs with a text scale of 1.5. The flutter_test font makes each tile only 48 pixels high, and at that height the sheet (432 pixels) still fits under the 9/16 cap. Scale 1.5 gives 52-pixel tiles, as the phone's fonts do.

## Risks / Trade-offs

- [The drag handle sits in the top padding of `useSafeArea`, so the sheet looks different on full height] → It only changes when the sheet is full height. Check on a device and compare with the screenshot.
- [The flutter_test view padding does not match a real gesture bar exactly] → Also run a manual check on the Android device from the screenshot, with three-button and gesture navigation.
