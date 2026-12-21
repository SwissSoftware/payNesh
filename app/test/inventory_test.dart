import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';
import 'support/fake_backend.dart';
import 'support/phone.dart';
import 'support/recording_file_saver.dart';

/// The inventory screen and its navigation entry (spec inventory, "Inventory
/// screen", "Minimum stock warning"; change add-optional-inventory, tasks 5.2
/// and 5.3).
typedef Items = ({int cola, int fanta, int tiramisu, int haircut});

Future<(AppHarness, Items)> start(
  WidgetTester tester, {
  bool admin = true,
  bool inventory = true,
  double? phoneWidth,
}) async {
  final app = AppHarness(tester);
  final b = app.backend;
  b.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
  b.addStaff('boss', 'admin', '1111', displayName: 'Boss');
  b.salon.useTemplate('counter');
  if (inventory) {
    b.salon.settings = {
      ...b.salon.settings,
      'features': {...b.salon.settings['features'] as Map, 'inventory': true},
    };
  }
  final drinks = b.addCategory('Drinks');
  final desserts = b.addCategory('Desserts');
  final services = b.addCategory('Services');
  final items = (
    cola: b.addItem(drinks, 'Cola', '4.50'),
    fanta: b.addItem(drinks, 'Fanta', '4.50'),
    tiramisu: b.addItem(desserts, 'Tiramisu', '9.00'),
    haircut: b.addItem(services, 'Haircut', '60.00'),
  );
  b.track(items.cola, 6, minStock: 6);
  b.track(items.fanta, 20, minStock: 5);
  b.track(items.tiramisu, 1, minStock: 2);
  await app.start();
  if (phoneWidth != null) await pumpPhone(tester, phoneWidth);
  await app.login(admin ? 'boss' : 'anna', admin ? '1111' : '4711');
  return (app, items);
}

Finder navLabel(String label) =>
    find.descendant(of: find.byType(NavigationRail), matching: find.text(label));

Future<void> openInventory(WidgetTester tester, {bool phone = false}) async {
  if (phone) {
    await tester.tap(find.byKey(const Key('nav-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inventory'));
  } else {
    await tester.tap(navLabel('Inventory'));
  }
  await tester.pumpAndSettle();
}

Finder item(int id) => find.byKey(Key('inventory-item-$id'));

String subtitle(WidgetTester tester, int id) => tester
    .widget<Text>(
      find.descendant(of: item(id), matching: find.byType(Text)).at(1),
    )
    .data!;

void main() {
  // Scenario "Open the inventory".
  testWidgets('lists all items by category with stock, minimum, and low mark', (tester) async {
    final (_, items) = await start(tester);
    await openInventory(tester);

    expect(find.text('Drinks'), findsOneWidget);
    expect(find.text('Desserts'), findsOneWidget);
    expect(subtitle(tester, items.cola), 'Stock 6 · minimum 6');
    expect(subtitle(tester, items.haircut), 'Not tracked');
    expect(find.byKey(Key('inventory-low-${items.cola}')), findsOneWidget);
    expect(find.byKey(Key('inventory-low-${items.fanta}')), findsNothing);
    expect(find.text('2 items low'), findsOneWidget);
  });

  // Spec inventory (change self-ordering), scenario "Count with reservations":
  // the inventory screen shows the reserved quantity.
  testWidgets('shows the quantity reserved by guest orders', (tester) async {
    final (app, items) = await start(tester);
    app.backend.reserve(items.fanta, 3);
    await openInventory(tester);

    expect(subtitle(tester, items.fanta), endsWith(' · 3 reserved'));
    expect(subtitle(tester, items.cola), 'Stock 6 · minimum 6');
  });

  // Scenario "Filter low items".
  testWidgets('the filter "Low stock" shows only low items', (tester) async {
    final (_, items) = await start(tester);
    await openInventory(tester);

    await tester.tap(find.byKey(const Key('inventory-filter-low')));
    await tester.pumpAndSettle();

    expect(item(items.cola), findsOneWidget);
    expect(item(items.tiramisu), findsOneWidget);
    expect(item(items.fanta), findsNothing);
    expect(item(items.haircut), findsNothing);
  });

  testWidgets('tracking an item needs a starting stock and writes it', (tester) async {
    final (app, items) = await start(tester);
    await openInventory(tester);
    await tester.tap(item(items.haircut));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('inventory-track')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('tracking-dialog-save')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a whole number from 0 to 99 999'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('tracking-dialog-stock')), '2.5');
    await tester.tap(find.byKey(const Key('tracking-dialog-save')));
    await tester.pumpAndSettle();
    expect(app.backend.stockOf(items.haircut), isNull);

    await tester.enterText(find.byKey(const Key('tracking-dialog-stock')), '12');
    await tester.tap(find.byKey(const Key('tracking-dialog-save')));
    await tester.pumpAndSettle();
    expect(app.backend.stockOf(items.haircut), 12);
    expect(subtitle(tester, items.haircut), 'Stock 12');
  });

  testWidgets('the count dialog rejects an empty reason', (tester) async {
    final (app, items) = await start(tester);
    await openInventory(tester);
    await tester.tap(item(items.fanta));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('inventory-count')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('count-dialog-stock')), '18');
    await tester.tap(find.byKey(const Key('count-dialog-save')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a reason'), findsOneWidget);
    expect(app.backend.stockOf(items.fanta), 20);

    await tester.enterText(find.byKey(const Key('count-dialog-reason')), '2 bottles broken');
    await tester.tap(find.byKey(const Key('count-dialog-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('count-dialog')), findsNothing);
    expect(app.backend.stockOf(items.fanta), 18);
    expect(app.backend.movements.last['note'], '2 bottles broken');
  });

  testWidgets('the journal lists entries newest first and exports Excel', (tester) async {
    final saver = RecordingFileSaver.install();
    final (_, items) = await start(tester);
    await openInventory(tester);
    await tester.tap(item(items.cola));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('inventory-receipt')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('receipt-dialog-qty')), '24');
    await tester.enterText(find.byKey(const Key('receipt-dialog-note')), 'Delivery');
    await tester.tap(find.byKey(const Key('receipt-dialog-save')));
    await tester.pumpAndSettle();
    expect(find.text('Stock 30 · minimum 6'), findsWidgets);
    expect(find.text('1 item low'), findsOneWidget);

    await tester.tap(find.byKey(const Key('inventory-journal')));
    await tester.pumpAndSettle();
    expect(find.text('Journal of all items'), findsOneWidget);
    final titles = tester
        .widgetList<ListTile>(find.descendant(of: find.byKey(const Key('journal-list')), matching: find.byType(ListTile)))
        .map((t) => (t.title! as Text).data)
        .toList();
    expect(titles.first, 'Cola · Goods receipt');
    expect(find.text('+24 → 30'), findsOneWidget);

    await tester.tap(find.byKey(const Key('inventory-excel')));
    await tester.pumpAndSettle();
    expect(saver.saved.single.name, startsWith('Inventory_'));
  });

  // Scenario "Inventory on a phone".
  testWidgets('inventory on a phone 360 px wide records a goods receipt', (tester) async {
    final (app, items) = await start(tester, phoneWidth: 360);
    await openInventory(tester, phone: true);
    expect(tester.takeException(), isNull);
    expect(item(items.cola), findsOneWidget);

    await tester.tap(item(items.cola));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inventory-detail')), findsOneWidget);
    await tester.tap(find.byKey(const Key('inventory-receipt')));
    await tester.pumpAndSettle();

    for (final key in ['receipt-dialog-qty', 'receipt-dialog-note', 'receipt-dialog-save']) {
      final rect = tester.getRect(find.byKey(Key(key)));
      expect(rect.left >= 0 && rect.right <= 360, isTrue, reason: '$key at $rect');
    }
    await tester.enterText(find.byKey(const Key('receipt-dialog-qty')), '24');
    await tester.tap(find.byKey(const Key('receipt-dialog-save')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(app.backend.stockOf(items.cola), 30);
    expect(find.text('Stock 30 · minimum 6'), findsOneWidget);
  });

  group('navigation entry', () {
    testWidgets('admins see it while inventory is on', (tester) async {
      await start(tester);
      expect(navLabel('Inventory'), findsOneWidget);
    });

    testWidgets('admins do not see it while inventory is off', (tester) async {
      await start(tester, inventory: false);
      expect(navLabel('Inventory'), findsNothing);
    });

    // Scenario "Waiter has no inventory" (app part).
    testWidgets('waiters do not see it', (tester) async {
      await start(tester, admin: false);
      expect(navLabel('Inventory'), findsNothing);
    });
  });
}
