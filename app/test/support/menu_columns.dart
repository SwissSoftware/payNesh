import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Helpers for the products-per-row choice behind the grid icon (change
/// denser-order-product-grid, design D3).

Finder columnsSelector() => find.byKey(const Key('menu-columns-selector'));

/// Chooses [columns] products per row; 0 is Auto.
Future<void> selectColumns(WidgetTester tester, int columns) async {
  await tester.tap(columnsSelector());
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('menu-columns-option-$columns')));
  await tester.pumpAndSettle();
}

/// The checked choice in the popup (0 for Auto); opens and closes the popup.
Future<int> selectedColumns(WidgetTester tester) async {
  await tester.tap(columnsSelector());
  await tester.pumpAndSettle();
  final checked = [
    for (final value in [0, 1, 2, 3, 4])
      if (tester
          .widget<CheckedPopupMenuItem<int>>(find.byKey(Key('menu-columns-option-$value')))
          .checked)
        value,
  ];
  // Closes the popup without choosing.
  await tester.tapAt(const Offset(1, 1));
  await tester.pumpAndSettle();
  expect(checked, hasLength(1), reason: 'exactly one choice is checked');
  return checked.single;
}
