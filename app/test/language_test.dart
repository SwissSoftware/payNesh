import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:paynesh_pos/api/api_client.dart';
import 'package:paynesh_pos/auth/token_store.dart';
import 'package:paynesh_pos/l10n/language.dart';
import 'package:paynesh_pos/l10n/language_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/app_harness.dart';
import 'support/table_picker.dart';

/// Spec localization, "Language before login" and "App follows the business
/// language" (change add-multilanguage-support, design D8).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  ApiClient installation(Object? language, {bool offline = false}) => ApiClient(
    baseUrl: 'http://backend',
    tokenStore: InMemoryTokenStore(),
    httpClient: MockClient((r) async {
      if (offline) throw http.ClientException('offline', r.url);
      return http.Response(
        jsonEncode({'businessName': 'Bistro', 'language': language}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );

  group('resolution order', () {
    test('first start on a Spanish phone uses Spanish', () async {
      final c = LanguageController(deviceLocales: const [Locale('es', 'ES')]);
      await c.restore(businessCode: null);
      expect(c.language, AppLanguage.es);
    });

    test('first start on an unsupported device language uses English', () async {
      final c = LanguageController(deviceLocales: const [Locale('pt', 'BR')]);
      await c.restore(businessCode: null);
      expect(c.language, AppLanguage.en);
    });

    test('the first supported device language wins', () async {
      final c = LanguageController(deviceLocales: const [Locale('pt'), Locale('it')]);
      await c.restore();
      expect(c.language, AppLanguage.it);
    });

    test('the language last seen for the business beats the device', () async {
      SharedPreferences.setMockInitialValues({'language_bistro': 'fr', 'language_other': 'it'});
      final c = LanguageController(deviceLocales: const [Locale('es')]);
      await c.restore(businessCode: 'bistro');
      expect(c.language, AppLanguage.fr);
      await c.restore(businessCode: 'other');
      expect(c.language, AppLanguage.it);
      await c.restore(businessCode: 'new');
      expect(c.language, AppLanguage.es);
    });

    test('the installation beats the stored language and is remembered', () async {
      SharedPreferences.setMockInitialValues({'language': 'fr'});
      final c = LanguageController(deviceLocales: const [Locale('en')]);
      await c.restore();
      await c.loadInstallation(installation('de'));
      expect(c.language, AppLanguage.de);
      await Future<void>.delayed(Duration.zero);
      expect((await SharedPreferences.getInstance()).getString('language'), 'de');

      final later = LanguageController(deviceLocales: const [Locale('en')]);
      await later.restore();
      expect(later.language, AppLanguage.de);
    });

    test('without connection or from an older backend the language stays', () async {
      SharedPreferences.setMockInitialValues({'language': 'it'});
      final c = LanguageController(deviceLocales: const [Locale('en')]);
      await c.restore();
      await c.loadInstallation(installation('de', offline: true));
      expect(c.language, AppLanguage.it);
      await c.loadInstallation(installation(null));
      expect(c.language, AppLanguage.it);
      await c.loadInstallation(installation('pt'));
      expect(c.language, AppLanguage.it);
    });

    test('the settings beat the installation until logout', () async {
      final c = LanguageController(deviceLocales: const [Locale('en')]);
      await c.restore();
      c.fromInstallation(AppLanguage.de);
      c.fromSettings(AppLanguage.fr);
      expect(c.language, AppLanguage.fr);
      c.fromSettings(null);
      expect(c.language, AppLanguage.fr);
      c.loggedOut();
      expect(c.language, AppLanguage.de);
    });

    test('listeners hear only real changes', () async {
      final c = LanguageController(deviceLocales: const [Locale('en')]);
      await c.restore();
      var calls = 0;
      c.addListener(() => calls++);
      c.fromSettings(AppLanguage.en);
      expect(calls, 0);
      c.fromSettings(AppLanguage.it);
      c.fromSettings(AppLanguage.it);
      expect(calls, 1);
    });
  });

  group('in the app', () {
    testWidgets('login screen of a French installation is French', (tester) async {
      final app = AppHarness(tester);
      app.backend.language = 'fr';
      await app.start();

      expect(app.loginScreen, findsOneWidget);
      final context = tester.element(app.loginScreen);
      expect(Localizations.localeOf(context), const Locale('fr'));
      expect(AppLocalizations.of(context).languageName, 'Français');
    });

    testWidgets('a waiter switches to French on the next settings load and keeps the draft', (
      tester,
    ) async {
      final app = AppHarness(tester);
      final b = app.backend;
      b.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
      final drinks = b.addCategory('Drinks');
      final cola = b.addItem(drinks, 'Cola', '4.50');
      final beer = b.addItem(drinks, 'Beer', '6.00');
      b.salon.settings = {...b.salon.settings, 'language': 'de'};
      await app.start();
      await app.login('anna', '4711');
      expect(app.language.language, AppLanguage.de);

      await closePicker(tester);
      await tester.tap(find.byKey(Key('menu-tile-$cola')));
      await tester.tap(find.byKey(Key('menu-tile-$beer')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('draft-line-1')), findsOneWidget);

      // An admin changes the language; this device loads the settings again.
      b.salon.settings = {...b.salon.settings, 'language': 'fr'};
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(app.language.language, AppLanguage.fr);
      expect(Localizations.localeOf(tester.element(find.byKey(const Key('draft-line-0')))), const Locale('fr'));
      expect(find.byKey(const Key('draft-line-0')), findsOneWidget);
      expect(find.byKey(const Key('draft-line-1')), findsOneWidget);
    });
  });

  group('ARB files', () {
    test('every language has exactly the keys and placeholders of English', () {
      final english = _arb('en');
      for (final language in ['de', 'fr', 'it', 'es']) {
        expect(arbDifferences(english, _arb(language)), isEmpty, reason: 'app_$language.arb');
      }
    });

    test('a missing key is reported', () {
      final english = {'a': 'A {name}', 'b': 'B', '@a': {}};
      expect(arbDifferences(english, {'a': 'A {name}'}), ['missing: b']);
      expect(arbDifferences(english, {'a': 'A', 'b': 'B'}), ['placeholders of a: {name} vs {}']);
      expect(arbDifferences(english, {'a': 'A {name}', 'b': 'B', 'c': 'C'}), ['extra: c']);
    });
  });
}

Map<String, dynamic> _arb(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync()) as Map<String, dynamic>;

/// Keys missing from or extra in [other], and keys whose top-level
/// placeholders differ (ICU plural/select branches are ignored).
List<String> arbDifferences(Map<String, dynamic> english, Map<String, dynamic> other) {
  bool message(String key) => !key.startsWith('@');
  final problems = <String>[];
  for (final key in english.keys.where(message)) {
    if (!other.containsKey(key)) {
      problems.add('missing: $key');
    } else {
      final a = _placeholders(english[key] as String);
      final b = _placeholders(other[key] as String);
      if (a.length != b.length || !a.containsAll(b)) {
        problems.add('placeholders of $key: {${a.join(', ')}} vs {${b.join(', ')}}');
      }
    }
  }
  for (final key in other.keys.where(message)) {
    if (!english.containsKey(key)) problems.add('extra: $key');
  }
  return problems;
}

/// Names of the placeholders on the top level, e.g. `count` of
/// `{count, plural, =1{one item} other{{count} items}}`.
Set<String> _placeholders(String message) {
  final names = <String>{};
  var depth = 0;
  for (var i = 0; i < message.length; i++) {
    if (message[i] == '{') {
      if (depth == 0) names.add(RegExp(r'^\{\s*(\w+)').firstMatch(message.substring(i))!.group(1)!);
      depth++;
    } else if (message[i] == '}') {
      depth--;
    }
  }
  return names;
}
