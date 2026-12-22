import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/guest/guest_app.dart';
import 'package:paynesh_pos/guest/guest_cart_store.dart';
import 'package:paynesh_pos/guest/guest_page.dart';

import 'support/fake_guest_backend.dart';

/// The guest ordering page (spec self-ordering, "Guest ordering page", "Guest
/// language", "Confirmation page", "Ordering monitor"; spec localization,
/// "Messages to guests in the guest's language"; change self-ordering, tasks
/// 7.1 to 7.3).
class GuestHarness {
  GuestHarness(this.tester);

  final WidgetTester tester;
  final backend = FakeGuestBackend();
  final store = InMemoryCartStore();
  final redirects = <String>[];
  late int margherita;
  late int beer;

  Future<void> start({
    String? token = 'tok12',
    String? guestKey,
    String? result,
    bool monitor = false,
    Locale browser = const Locale('en'),
    Size size = const Size(1200, 1000),
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // A new key per start: coming back from the payment page loads the page anew.
    await tester.pumpWidget(GuestApp(
      key: UniqueKey(),
      api: backend.api(),
      token: token,
      guestKey: guestKey,
      result: result,
      monitor: monitor,
      browserLocale: browser,
      store: store,
      redirect: (url) async => redirects.add(url),
    ));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      // A spinner keeps animating; just let the requests finish.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }
  }

  void menu() {
    beer = backend.addItem('Drinks', 'Beer', 600);
    margherita = backend.addItem('Pizza', 'Margherita', 1250);
  }

  Future<void> add(int item, [int times = 1]) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byKey(Key('guest-add-$item')));
      await tester.pump();
    }
  }

  Future<void> name(String name) async {
    await tester.enterText(find.byKey(const Key('guest-name')), name);
    await tester.pump();
  }

  Future<void> pay() async {
    await tester.ensureVisible(find.byKey(const Key('guest-pay')));
    await tester.tap(find.byKey(const Key('guest-pay')));
    await tester.pumpAndSettle();
  }
}

void main() {
  group('language', () {
    testWidgets('English tourist in a German business', (tester) async {
      final h = GuestHarness(tester)..menu();

      await h.start(browser: const Locale('en', 'GB'));

      expect(find.text('Your order'), findsOneWidget);
      expect(find.text('Table 12 · Terrace window'), findsOneWidget);
      await h.add(h.beer);
      await h.name('Mia');
      await h.pay();
      expect(h.backend.submits.single.language, 'en');
    });

    testWidgets('Unsupported browser language', (tester) async {
      final h = GuestHarness(tester)..menu();
      h.backend.language = 'fr';

      await h.start(browser: const Locale('pt', 'BR'));

      expect(find.text('Votre commande'), findsOneWidget);
      expect(h.backend.languages.last, 'fr');
    });

    testWidgets('the guest can switch the language', (tester) async {
      final h = GuestHarness(tester)..menu();
      await h.start(browser: const Locale('de'));
      expect(find.text('Ihre Bestellung'), findsOneWidget);

      await tester.tap(find.byKey(const Key('guest-language')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('guest-language-es')));
      await tester.pumpAndSettle();

      expect(find.text('Su pedido'), findsOneWidget);
    });

    testWidgets('Sold-out message in Italian', (tester) async {
      final h = GuestHarness(tester)..menu();
      await h.start(browser: const Locale('it', 'CH'));
      await h.add(h.margherita);
      await h.name('Luca');
      h.backend.nextSubmitSoldOut = true;

      await h.pay();

      expect(find.text('Scorte insufficienti: Margherita'), findsOneWidget);
      expect(h.redirects, isEmpty);
    });

    test('the guest app imports nothing from the staff login, session, or token code', () {
      final seen = <String>{};
      final pending = [for (final f in Directory('lib/guest').listSync()) if (f.path.endsWith('.dart')) f.path];
      while (pending.isNotEmpty) {
        final path = File(pending.removeLast()).absolute.path;
        if (!seen.add(path)) continue;
        for (final match in RegExp(r'''^import '([^']+)';''', multiLine: true).allMatches(File(path).readAsStringSync())) {
          final target = match.group(1)!;
          if (target.startsWith('package:paynesh_pos/')) {
            pending.add('lib/${target.substring('package:paynesh_pos/'.length)}');
          } else if (!target.contains(':')) {
            pending.add(File(path).parent.uri.resolve(target).toFilePath());
          }
        }
      }
      final libDir = Directory('lib').absolute.path;
      final reached = [for (final p in seen) p.substring(libDir.length + 1)];
      expect(reached, contains('guest/guest_page.dart'));
      expect(reached.where((p) => p.startsWith('auth/') || p.startsWith('api/') || p.startsWith('home/')), isEmpty);
    });
  });

  group('ordering', () {
    testWidgets('Guest opens the page', (tester) async {
      final h = GuestHarness(tester)..menu();

      await h.start();

      expect(find.text('Sonne'), findsOneWidget);
      expect(find.text('Drinks'), findsOneWidget);
      expect(find.text('Beer'), findsOneWidget);
      expect(find.textContaining('6.00 CHF'), findsOneWidget);
      expect(find.textContaining('12.50 CHF'), findsOneWidget);
      expect(find.byKey(const Key('guest-cart-empty')), findsOneWidget);
    });

    testWidgets('the not-available message replaces the menu', (tester) async {
      final h = GuestHarness(tester)..menu();
      h.backend.state = 'not_available';

      await h.start(browser: const Locale('de'));

      expect(find.text('Selbstbestellung ist momentan nicht verfügbar, bitte bei unserem Personal bestellen'),
          findsOneWidget);
      expect(find.text('Beer'), findsNothing);
    });

    testWidgets('other QR code states block ordering', (tester) async {
      final h = GuestHarness(tester)..menu();
      h.backend.state = 'scan_table_code';
      await h.start();
      expect(find.text('Please scan the QR code on your table'), findsOneWidget);
      expect(find.byKey(const Key('guest-pay')), findsNothing);
    });

    testWidgets('sold-out items cannot be added', (tester) async {
      final h = GuestHarness(tester)..menu();
      h.backend.soldOut.add(h.margherita);

      await h.start();

      expect(find.byKey(Key('guest-sold-out-${h.margherita}')), findsOneWidget);
      expect(find.byKey(Key('guest-add-${h.margherita}')), findsNothing);
    });

    testWidgets('Guest name required', (tester) async {
      final h = GuestHarness(tester)..menu();
      await h.start();
      await h.add(h.beer, 2);

      await h.pay();

      expect(find.text('Enter your name'), findsOneWidget);
      expect(h.backend.submits, isEmpty);
      expect(h.redirects, isEmpty);
    });

    testWidgets('Line note', (tester) async {
      final h = GuestHarness(tester)..menu();
      await h.start();
      await h.add(h.margherita);

      await tester.tap(find.byKey(const Key('guest-note-0')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('guest-note-field')), 'no olives');
      await tester.tap(find.byKey(const Key('guest-note-save')));
      await tester.pumpAndSettle();

      expect(find.text('> no olives'), findsOneWidget);
      await h.name('Mia');
      await h.pay();
      final line = (h.backend.submits.single.body['lines'] as List).single as Map;
      expect(line['note'], 'no olives');
    });

    testWidgets('cart quantities and total in the order-screen format', (tester) async {
      final h = GuestHarness(tester)..menu();
      await h.start();

      await h.add(h.beer, 2);
      await h.add(h.margherita);
      await tester.tap(find.byKey(const Key('guest-minus-0')));
      await tester.pump();

      expect(find.byKey(const Key('guest-qty-0')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('guest-total'))).data, '18.50 CHF');
      expect(find.text('Pay 18.50 CHF'), findsOneWidget);
    });

    testWidgets('submitting saves the cart and opens the payment page', (tester) async {
      final h = GuestHarness(tester)..menu();
      await h.start();
      await h.add(h.beer, 2);
      await h.name('Mia');

      await h.pay();

      expect(h.redirects, ['https://pay.example/?payment=gk1']);
      expect(h.backend.submits.single.body['guestName'], 'Mia');
      expect(h.backend.submits.single.body['entry'], 'tok12');
      expect(h.backend.submits.single.key, isNotNull);
      expect(h.store.cart!.lines.single.qty, 2);
    });

    testWidgets('Confirmation at a table', (tester) async {
      final h = GuestHarness(tester)..menu();
      await h.start();
      await h.add(h.margherita);
      await h.name('Mia');
      await h.pay();
      h.backend.capture('gk1');

      // Back from the payment page.
      await h.start(guestKey: 'gk1', result: 'success');

      expect(find.byKey(const Key('guest-confirmation')), findsOneWidget);
      expect(find.text('Order 41'), findsOneWidget);
      expect(find.text('Mia'), findsOneWidget);
      expect(find.byKey(const Key('guest-confirmation-time')), findsOneWidget);
      expect(find.text('Your order is brought to table 12'), findsOneWidget);
      expect(find.text('1 × Margherita'), findsOneWidget);
      expect(find.text('Paid: 12.50 CHF'), findsOneWidget);
      expect(h.store.cart, isNull);
    });

    testWidgets('confirmation at the counter waits for the capture', (tester) async {
      final h = GuestHarness(tester)..menu();
      h.backend
        ..tables = false
        ..tableNumber = null;
      await h.start();
      expect(find.text('Pickup at the counter'), findsOneWidget);
      await h.add(h.beer, 2);
      await h.name('Tom');
      await h.pay();

      await h.start(guestKey: 'gk1', result: 'success', settle: false);
      expect(find.byKey(const Key('guest-waiting')), findsOneWidget);
      h.backend.capture('gk1');
      await tester.pump(GuestPage.pollInterval);
      await tester.pumpAndSettle();

      expect(find.text('Please pick up your order at the counter'), findsOneWidget);
      // Stops polling once paid.
      final polls = h.backend.orderPolls;
      await tester.pump(GuestPage.pollInterval * 3);
      expect(h.backend.orderPolls, polls);
    });

    testWidgets('Payment cancelled', (tester) async {
      final h = GuestHarness(tester)..menu();
      await h.start();
      await h.add(h.beer, 2);
      await h.add(h.margherita);
      await h.name('Mia');
      await h.pay();

      await h.start(guestKey: 'gk1', result: 'cancel');

      expect(find.text('The payment was cancelled. Your order is still here, you can pay again.'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('guest-total'))).data, '24.50 CHF');
      expect(tester.widget<TextField>(find.byKey(const Key('guest-name'))).controller!.text, 'Mia');
      await h.pay();
      expect(h.backend.submits, hasLength(2));
      expect(h.redirects.last, 'https://pay.example/?payment=gk2');
    });

    testWidgets('phone layout: one column with a button to the cart', (tester) async {
      final h = GuestHarness(tester)..menu();
      await h.start(size: const Size(390, 800));
      await h.add(h.beer);

      expect(find.byKey(const Key('guest-to-cart')), findsOneWidget);
      await tester.tap(find.byKey(const Key('guest-to-cart')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('guest-pay')).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('monitor', () {
    Future<GuestHarness> startMonitor(WidgetTester tester) async {
      final h = GuestHarness(tester)..menu();
      h.backend
        ..tables = false
        ..tableNumber = null;
      await h.start(token: 'biztok', monitor: true);
      return h;
    }

    testWidgets('Pay on the phone', (tester) async {
      final h = await startMonitor(tester);
      await h.add(h.beer);
      await h.name('Mia');

      await h.pay();

      expect(find.byKey(const Key('guest-payment-qr')), findsOneWidget);
      expect(h.redirects, isEmpty);
      expect(h.store.cart, isNull);
      h.backend.capture('gk1');
      await tester.pump(GuestPage.pollInterval);
      await tester.pump();
      expect(find.byKey(const Key('guest-confirmation')), findsOneWidget);
    });

    testWidgets('Next guest sees nothing of the previous one', (tester) async {
      final h = await startMonitor(tester);
      await h.add(h.beer, 2);
      await h.name('Mia');
      await h.pay();
      h.backend.capture('gk1');
      await tester.pump(GuestPage.pollInterval);
      await tester.pump();
      expect(find.text('Mia'), findsOneWidget);

      await tester.pump(GuestPage.confirmationTime);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('guest-cart-empty')), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(const Key('guest-name'))).controller!.text, isEmpty);
      expect(find.text('Mia'), findsNothing);
    });

    testWidgets('Guest walks away', (tester) async {
      final h = await startMonitor(tester);
      await h.add(h.beer, 3);
      await tester.pump(const Duration(seconds: 89));
      expect(find.byKey(const Key('guest-cart-empty')), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('guest-cart-empty')), findsOneWidget);
    });

    testWidgets('input restarts the inactivity time', (tester) async {
      final h = await startMonitor(tester);
      await h.add(h.beer);
      await tester.pump(const Duration(seconds: 60));
      await h.add(h.beer);
      await tester.pump(const Duration(seconds: 60));

      expect(find.byKey(const Key('guest-cart-empty')), findsNothing);
    });

    testWidgets('Guest abandons payment on the monitor', (tester) async {
      final h = await startMonitor(tester);
      await h.add(h.beer);
      await h.name('Mia');
      await h.pay();
      expect(find.byKey(const Key('guest-payment-qr')), findsOneWidget);

      await tester.pump(GuestPage.inactivityTime);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('guest-payment-qr')), findsNothing);
      expect(find.byKey(const Key('guest-cart-empty')), findsOneWidget);
      // No more polling for the abandoned order.
      final polls = h.backend.orderPolls;
      await tester.pump(GuestPage.pollInterval * 3);
      expect(h.backend.orderPolls, polls);
    });
  });
}
