import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';
import 'support/fake_file_picker.dart';
import 'support/logo_server.dart';
import 'support/phone.dart';
import 'support/test_image.dart';

/// The business logo in the home top bar (change
/// show-business-logo-in-app-bar, spec app-branding).

const _logo1 = '/logos/logo-1.png';
const _logo2 = '/logos/logo-2.png';

/// A widget test while both logo paths are served; logo 1 is very wide
/// (1200 × 200 px).
void _logoTest(
  String description,
  Future<void> Function(WidgetTester tester, LogoServer server) body,
) => testWidgets(description, (tester) async {
  await withLogoServer({
    _logo1: solidPng(1200, 200),
    _logo2: solidPng(200, 200),
  }, (server) => body(tester, server));
});

/// Layout sizes are doubles, so compare them with a small tolerance.
void _expectSize(Size size, double width, double height) {
  expect(size.width, closeTo(width, 0.01));
  expect(size.height, closeTo(height, 0.01));
}

void _expectGap(Rect before, Rect after) =>
    expect(after.left - before.right, closeTo(12, 0.01));

/// "Restaurant Bären" with Anna (waiter), Boss (admin) and a kitchen station,
/// and [logoUrl] as the uploaded logo.
AppHarness _app(
  WidgetTester tester, {
  String? logoUrl,
  String language = 'en',
}) {
  final app = AppHarness(tester);
  final b = app.backend;
  b.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
  b.addStaff('boss', 'admin', '1111', displayName: 'Boss');
  b.addStaff('kitchen', 'station', '5555', displayName: 'Kitchen');
  b.salon.settings = {
    ...b.salon.settings,
    'businessName': 'Restaurant Bären',
    'logoUrl': logoUrl,
    'language': language,
  };
  return app;
}

Future<void> _login(AppHarness app, String user, String pin) async {
  await app.start();
  await app.login(user, pin);
  await loadImages(app.tester);
}

Finder _inAppBar(Finder f) =>
    find.descendant(of: find.byType(AppBar), matching: f);

Finder get _businessLogo => _inAppBar(find.byKey(const Key('business-logo')));

/// The rendered business logo; absent while loading or after a failed load.
Finder get _logoImage =>
    find.descendant(of: _businessLogo, matching: find.byType(RawImage));

/// The URL the top bar's business logo loads.
String _logoUrl(WidgetTester tester) =>
    (tester
                .widget<Image>(
                  find.descendant(
                    of: _businessLogo,
                    matching: find.byType(Image),
                  ),
                )
                .image
            as NetworkImage)
        .url;

void main() {
  // Task 3.1.
  group('top bar', () {
    _logoTest(
      'waiter on Orders: PayNesh logo, then business logo, then title',
      (tester, server) async {
        final app = _app(tester, logoUrl: _logo1);
        await _login(app, 'anna', '4711');

        expect(_logoUrl(tester), 'http://backend$_logo1');
        final payNesh = tester.getRect(
          _inAppBar(find.byKey(const Key('app-logo'))),
        );
        final business = tester.getRect(_logoImage);
        final title = tester.getRect(_inAppBar(find.text('Order')));
        _expectGap(payNesh, business);
        _expectGap(business, title);
        // Not taller than the PayNesh mark, aspect ratio kept (1200 × 200).
        _expectSize(business.size, 120, 20);
      },
    );

    _logoTest('a station sees the business logo next to the PayNesh logo', (
      tester,
      server,
    ) async {
      final app = _app(tester, logoUrl: _logo1);
      await _login(app, 'kitchen', '5555');

      expect(_inAppBar(find.text('Station')), findsOneWidget);
      expect(_inAppBar(find.byKey(const Key('app-logo'))), findsOneWidget);
      expect(_logoImage, findsOneWidget);
    });

    testWidgets('without a logo the top bar is as before', (tester) async {
      final app = _app(tester);
      await _login(app, 'anna', '4711');

      expect(find.byKey(const Key('business-logo')), findsNothing);
      final payNesh = tester.getRect(
        _inAppBar(find.byKey(const Key('app-logo'))),
      );
      final title = tester.getRect(_inAppBar(find.text('Order')));
      _expectGap(payNesh, title);
    });

    _logoTest('a wide logo on a 360 px phone leaves the controls visible', (
      tester,
      server,
    ) async {
      final app = _app(tester, logoUrl: _logo1);
      await _login(app, 'anna', '4711');
      await pumpPhone(tester, 360);

      expect(tester.takeException(), isNull);
      _expectSize(tester.getSize(_logoImage), 64, 64 / 6);
      for (final key in ['app-logo', 'current-user', 'logout']) {
        expect(
          _inAppBar(find.byKey(Key(key))).hitTestable(),
          findsOneWidget,
          reason: key,
        );
        final rect = tester.getRect(_inAppBar(find.byKey(Key(key))));
        expect(
          rect.left >= 0 && rect.right <= 360,
          isTrue,
          reason: '$key at $rect',
        );
      }
    });

    _logoTest('a logo that cannot be loaded leaves the top bar as before', (
      tester,
      server,
    ) async {
      final app = _app(tester, logoUrl: '/logos/missing.png');
      await _login(app, 'anna', '4711');

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.broken_image), findsNothing);
      expect(_logoImage, findsNothing);
      final payNesh = tester.getRect(
        _inAppBar(find.byKey(const Key('app-logo'))),
      );
      final title = tester.getRect(_inAppBar(find.text('Order')));
      _expectGap(payNesh, title);
    });

    _logoTest('while the settings load only the PayNesh logo is shown', (
      tester,
      server,
    ) async {
      final app = _app(tester, logoUrl: _logo1);
      final gate = app.backend.settingsGate = Completer<void>();
      await app.start();
      await tester.enterText(find.byKey(const Key('login-username')), 'anna');
      await tester.enterText(find.byKey(const Key('login-pin')), '4711');
      await tester.tap(find.byKey(const Key('login-submit')));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(_inAppBar(find.byKey(const Key('app-logo'))), findsOneWidget);
      expect(find.byKey(const Key('business-logo')), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      await loadImages(tester);
      expect(_logoImage, findsOneWidget);
    });
  });

  // Task 3.2.
  group('updates', () {
    _logoTest('an admin uploads and removes the logo, the top bar follows', (
      tester,
      server,
    ) async {
      final picker = FakeFilePicker.install('baeren.png', solidPng(1200, 200));
      addTearDown(picker.restore);
      final app = _app(tester);
      await _login(app, 'boss', '1111');
      // Tall enough that the settings list builds the logo buttons.
      tester.view.physicalSize = const Size(1280, 4000);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text('Settings'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('business-logo')), findsNothing);

      await tester.tap(find.byKey(const Key('logo-upload')));
      await tester.pumpAndSettle();
      await loadImages(tester);
      expect(_logoUrl(tester), 'http://backend$_logo1');
      expect(_logoImage, findsOneWidget);

      await tester.tap(find.byKey(const Key('logo-remove')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('business-logo')), findsNothing);
    });

    _logoTest('a waiter sees a replaced logo after returning to the app', (
      tester,
      server,
    ) async {
      final app = _app(tester, logoUrl: _logo1);
      await _login(app, 'anna', '4711');
      expect(_logoUrl(tester), 'http://backend$_logo1');

      app.backend.salon.settings = {
        ...app.backend.salon.settings,
        'logoUrl': _logo2,
      };
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      await loadImages(tester);

      expect(_logoUrl(tester), 'http://backend$_logo2');
      expect(_logoImage, findsOneWidget);
      expect(server.requested.last.path, _logo2);
    });
  });

  // Task 3.3.
  _logoTest(
    'screen readers hear "PayNesh POS" and "Logo Restaurant Bären" once',
    (tester, server) async {
      final semantics = tester.ensureSemantics();
      final app = _app(tester, logoUrl: _logo1, language: 'de');
      await _login(app, 'anna', '4711');

      expect(find.bySemanticsLabel('PayNesh POS'), findsOneWidget);
      expect(find.bySemanticsLabel('Logo Restaurant Bären'), findsOneWidget);
      semantics.dispose();
    },
  );
}
