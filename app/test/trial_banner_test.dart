import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/l10n/app_localizations.dart';
import 'package:paynesh_pos/settings/trial_banner.dart';

import 'support/app_harness.dart';

/// Spec trial-licensing, "Trial hint in the app" and "No licence offer in the
/// iOS app" (change add-registration-and-trial).
const _trial = {
  'plan': 'trial',
  'validUntil': '2027-03-31',
  'remainingDays': 12,
  'licenseUrl': 'https://paynesh.test/licence?b=baeren&t=abc',
};

void main() {
  final banner = find.byKey(const Key('trial-banner'));
  final button = find.byKey(const Key('trial-request-license'));

  Future<AppHarness> loggedIn(
    WidgetTester tester,
    String role, {
    Map<String, dynamic>? license = _trial,
  }) async {
    final app = AppHarness(tester);
    if (license != null) app.backend.license = license;
    final staff = app.backend.addStaff('user', role, '1111', displayName: 'User');
    if (role == 'station') staff.printerIds = [app.backend.addPrinter('Bar')];
    await app.start();
    await app.login('user', '1111');
    expect(app.currentUser('User'), findsOneWidget);
    return app;
  }

  testWidgets('admins see the remaining days and the last day on every section', (tester) async {
    await loggedIn(tester, 'admin');

    expect(find.text('12 trial days left, until 31.03.2027'), findsOneWidget);
    for (final icon in [Icons.receipt_long, Icons.badge, Icons.settings]) {
      await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.byIcon(icon)));
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
    }
  });

  testWidgets('waiters see no hint and do not ask for it', (tester) async {
    final app = await loggedIn(tester, 'waiter');
    expect(banner, findsNothing);
    expect(app.backend.licenseRequests, 0);
  });

  testWidgets('stations see no hint', (tester) async {
    final app = await loggedIn(tester, 'station');
    expect(banner, findsNothing);
    expect(app.backend.licenseRequests, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a licensed business shows no hint', (tester) async {
    await loggedIn(tester, 'admin', license: {..._trial, 'plan': 'licensed'});
    expect(banner, findsNothing);
  });

  testWidgets('an on-site installation shows no hint', (tester) async {
    await loggedIn(tester, 'admin', license: null);
    expect(banner, findsNothing);
  });

  testWidgets('the hint disappears when the settings are loaded after the licence', (tester) async {
    final app = await loggedIn(tester, 'admin');
    expect(banner, findsOneWidget);

    app.backend.license = {..._trial, 'plan': 'licensed', 'validUntil': null, 'remainingDays': null};
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(banner, findsNothing);
  });

  testWidgets('Android offers the licence request, the iOS app only names the e-mail', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await loggedIn(tester, 'admin');
    expect(button, findsOneWidget);
    expect(find.textContaining('e-mail'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await loggedIn(tester, 'admin');
    expect(button, findsNothing);
    expect(
      find.text('12 trial days left, until 31.03.2027. Details were sent by e-mail.'),
      findsOneWidget,
    );
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the button opens the personal page in the app language', (tester) async {
    final opened = <Uri>[];
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: TrialBanner(
          status: LicenseStatus.fromJson({..._trial, 'remainingDays': 0}),
          openUrl: (url) async => opened.add(url),
        ),
      ),
    ));

    expect(find.text('Letzter Testtag: 31.03.2027'), findsOneWidget);
    await tester.tap(find.text('Lizenz anfordern'));
    expect(opened, [Uri.parse('https://paynesh.test/licence?b=baeren&t=abc&lang=de')]);
  });
}
