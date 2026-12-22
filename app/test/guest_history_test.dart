import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/orders/order_history_screen.dart' show formatTime;

import 'support/app_harness.dart';

/// Guest orders in the order history (spec order-taking, "Guest orders in the
/// order history"; spec self-ordering, "Paid but unprinted warning"; change
/// self-ordering, tasks 8.1 and 8.2).
Future<(AppHarness, int)> start(WidgetTester tester, {bool selfOrdering = true}) async {
  final app = AppHarness(tester);
  final b = app.backend;
  b.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
  final pizza = b.addItem(b.addCategory('Pizzas'), 'Margherita', '12.50');
  (b.salon.settings['features'] as Map)['self-ordering'] = selfOrdering;
  await app.start();
  await app.login('anna', '4711');
  return (app, pizza);
}

Future<void> openHistory(WidgetTester tester) async {
  await tester.tap(find.text('History'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Paid guest order listed', (tester) async {
    final (app, pizza) = await start(tester);
    final order = app.backend.addGuestOrder('12', 'Mia', [(pizza, 1)]);
    app.backend.addTicket(order, status: 'pending');

    await openHistory(tester);

    final id = order['id'];
    expect(find.byKey(Key('guest-mark-$id')), findsOneWidget);
    final subtitle = tester.widget<Text>(find.byKey(Key('history-subtitle-$id'))).data!;
    expect(subtitle, contains('Guest: Mia'));
    // Shown in the device's time zone (CI runs in UTC).
    expect(subtitle, contains(formatTime(DateTime.parse(order['sentAt'] as String))));
    expect(find.text('Table 12'), findsOneWidget);
    expect(find.textContaining('12.50'), findsOneWidget);
    expect(find.byKey(Key('print-status-$id')), findsOneWidget);
  });

  testWidgets('Filter by guest name', (tester) async {
    final (app, pizza) = await start(tester);
    final mia = app.backend.addGuestOrder('12', 'Mia', [(pizza, 1)]);
    final emil = app.backend.addGuestOrder('3', 'Emil', [(pizza, 1)]);
    final tom = app.backend.addGuestOrder('4', 'Tom', [(pizza, 1)]);
    final staff = app.backend.addSentOrder('5', app.backend.staff.first, [(pizza, 1)]);
    await openHistory(tester);

    await tester.enterText(find.byKey(const Key('history-filter-guest')), 'mi');
    await tester.pumpAndSettle();

    expect(find.byKey(Key('history-order-${mia['id']}')), findsOneWidget);
    expect(find.byKey(Key('history-order-${emil['id']}')), findsOneWidget);
    expect(find.byKey(Key('history-order-${tom['id']}')), findsNothing);
    expect(find.byKey(Key('history-order-${staff['id']}')), findsNothing);
  });

  testWidgets('no guest filter or warning while self-ordering is off', (tester) async {
    final (app, _) = await start(tester, selfOrdering: false);
    await openHistory(tester);

    expect(find.byKey(const Key('history-filter-guest')), findsNothing);
    expect(app.backend.unprintedPolls, 0);
  });

  testWidgets('Reprint a guest ticket', (tester) async {
    final (app, pizza) = await start(tester);
    final order = app.backend.addGuestOrder('12', 'Mia', [(pizza, 1)]);
    final ticket = app.backend.addTicket(order, status: 'failed', error: 'paper end');
    await openHistory(tester);
    await tester.tap(find.byKey(Key('history-order-${order['id']}')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('print-warning-reprint-${ticket['id']}')));
    await tester.pumpAndSettle();

    final tickets = order['tickets'] as List;
    expect((tickets.last as Map)['kind'], 'reprint');
    expect((tickets.last as Map)['reprintOf'], ticket['id']);
  });

  testWidgets('Kitchen printer out of paper', (tester) async {
    final (app, pizza) = await start(tester);
    final order = app.backend.addGuestOrder('12', 'Mia', [(pizza, 1)]);
    app.backend.unprintedGuestOrders = [
      {
        'orderId': order['id'],
        'guestName': 'Mia',
        'tableLabel': '12',
        'sentAt': '2026-10-29T18:30:00Z',
        'problems': ['Kitchen: paper end'],
      },
    ];

    await openHistory(tester);

    expect(find.byKey(const Key('history-unprinted-guest')), findsOneWidget);
    expect(find.text('Paid guest orders not printed'), findsOneWidget);
    final time = formatTime(DateTime.parse('2026-10-29T18:30:00Z'));
    expect(find.text('Mia · Table 12 · $time · Kitchen: paper end'), findsOneWidget);
  });
}
