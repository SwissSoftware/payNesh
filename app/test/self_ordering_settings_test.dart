import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/api/api_client.dart';
import 'package:paynesh_pos/auth/token_store.dart';
import 'package:paynesh_pos/l10n/language.dart';
import 'package:paynesh_pos/settings/settings_api.dart';
import 'package:paynesh_pos/settings/settings_controller.dart';
import 'package:paynesh_pos/settings/settings_screen.dart';

import 'support/fake_backend.dart';

/// The self-ordering switch (spec business-features, "Self-ordering only on
/// hosted installations"; task 8.3) and the payment provider settings (spec
/// online-payment, "Payment provider settings"; task 3.3) of the admin
/// settings screen.
Future<FakeBackend> pumpSettings(
  WidgetTester tester, {
  bool hosted = true,
  double width = 1400,
  void Function(FakeBackend)? setUp,
  Future<bool> Function(Uri url)? openUrl,
}) async {
  tester.view.physicalSize = Size(width, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = FakeBackend()..addStaff('boss', 'admin', '1111');
  backend.sessions['t'] = backend.staff.first;
  backend.salon.useTemplate('counter');
  backend.salon.settings = {...backend.salon.settings, 'selfOrderingAvailable': hosted};
  setUp?.call(backend);
  final api = SettingsApi(
    ApiClient(baseUrl: 'http://backend', tokenStore: InMemoryTokenStore()..token = 't', httpClient: backend.client),
  );
  final controller = SettingsController(api);
  await controller.load();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SettingsScreen(api: api, controller: controller, currentUserName: 'Boss', pickImage: () async => null, openUrl: openUrl),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return backend;
}

SwitchListTile selfOrderingSwitch(WidgetTester tester) =>
    tester.widget<SwitchListTile>(find.byKey(const Key('feature-self-ordering')));

TextField field(WidgetTester tester, String key) => tester.widget<TextField>(find.byKey(Key(key)));

void main() {
  group('self-ordering switch', () {
    testWidgets('on-site installations show it as not available', (tester) async {
      await pumpSettings(tester, hosted: false);

      expect(selfOrderingSwitch(tester).onChanged, isNull);
      expect(
        find.text('Not available: self-ordering is only available on hosted installations'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('payment-provider')), findsNothing);
    });

    testWidgets('hosted installations switch it on without tables', (tester) async {
      final backend = await pumpSettings(tester);

      expect(selfOrderingSwitch(tester).onChanged, isNotNull);
      await tester.tap(find.byKey(const Key('feature-self-ordering')));
      await tester.pumpAndSettle();

      expect(backend.salon.has('self-ordering'), isTrue);
      expect(backend.salon.has('tables'), isFalse);
      expect(selfOrderingSwitch(tester).value, isTrue);
    });
  });

  group('payment provider', () {
    testWidgets('the secret field is never prefilled and "secret saved" is shown', (tester) async {
      final backend = await pumpSettings(
        tester,
        setUp: (b) {
          b.salon.paymentSecret = 'good';
          b.salon.paymentProvider = {
            ...b.salon.paymentProvider,
            'provider': 'payrexx',
            'instance': 'baeren',
            'secretSaved': true,
          };
        },
      );

      expect(field(tester, 'payment-instance').controller!.text, 'baeren');
      expect(field(tester, 'payment-secret').controller!.text, isEmpty);
      expect(field(tester, 'payment-secret').obscureText, isTrue);
      expect(find.text('Secret saved. Leave empty to keep it.'), findsOneWidget);
      expect(find.text('Payrexx'), findsOneWidget);

      // Saving with an empty field keeps the stored secret.
      await tester.enterText(find.byKey(const Key('payment-instance')), 'sonne');
      await tester.tap(find.byKey(const Key('payment-save')));
      await tester.pumpAndSettle();
      expect(backend.salon.paymentProvider['instance'], 'sonne');
      expect(backend.salon.paymentSecret, 'good');
      expect(field(tester, 'payment-secret').controller!.text, isEmpty);
    });

    testWidgets('saving a new secret clears the field, and the test reports the result', (tester) async {
      final backend = await pumpSettings(tester);
      expect(find.text('Secret saved. Leave empty to keep it.'), findsNothing);

      await tester.enterText(find.byKey(const Key('payment-instance')), 'baeren');
      await tester.enterText(find.byKey(const Key('payment-secret')), 'wrong');
      await tester.tap(find.byKey(const Key('payment-save')));
      await tester.pumpAndSettle();

      expect(backend.salon.paymentSecret, 'wrong');
      expect(field(tester, 'payment-secret').controller!.text, isEmpty);
      expect(find.text('Secret saved. Leave empty to keep it.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('payment-test')));
      await tester.pumpAndSettle();
      expect(find.text('The payment provider rejected the credentials'), findsOneWidget);
    });

    testWidgets('below 720 px the fields stack and fit', (tester) async {
      await pumpSettings(tester, width: 360);

      final instance = tester.getRect(find.byKey(const Key('payment-instance')));
      final secret = tester.getRect(find.byKey(const Key('payment-secret')));
      expect(secret.top, greaterThan(instance.bottom));
      expect(instance.right, lessThanOrEqualTo(360));
      expect(tester.takeException(), isNull);
    });
  });
}
