import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/l10n/language.dart';

import 'support/app_harness.dart';

/// Every main screen builds in every language without an exception (change
/// add-multilanguage-support, task 7.1; spec localization, "All languages
/// complete").
void main() {
  for (final language in AppLanguage.values) {
    testWidgets('main screens in ${language.nativeName}', (tester) async {
      final app = AppHarness(tester);
      final b = app.backend;
      b.language = language.code;
      b.license = {
        'plan': 'trial',
        'validUntil': '2027-03-31',
        'remainingDays': 1,
        'licenseUrl': 'https://paynesh.test/licence?b=baeren&t=abc',
      };
      b.addStaff('boss', 'admin', '1111', displayName: 'Boss');
      b.salon.useSalon();
      b.salon.settings = {
        ...b.salon.settings,
        'language': language.code,
        'features': {...b.salon.settings['features'] as Map, 'tables': true, 'sales-report': true},
      };
      final drinks = b.addCategory('Drinks');
      b.addItem(drinks, 'Cola', '4.50');
      b.addTable('1');
      b.addPrinter('Bar', categoryIds: [drinks]);
      b.salon.addCustomer('Laura', 'Meier');
      b.addSentOrder('1', b.staff.first, const []);

      await app.start();
      expect(app.loginScreen, findsOneWidget);
      expect(Localizations.localeOf(tester.element(app.loginScreen)), language.locale);
      expect(tester.takeException(), isNull);

      await app.login('boss', '1111');
      expect(tester.takeException(), isNull);
      expect(
        find.textContaining(lookupAppLocalizations(language.locale).trialDaysLeft(1, '31.03.2027')),
        findsOneWidget,
      );

      for (final icon in const [
        Icons.add_shopping_cart, // order
        Icons.receipt_long, // history
        Icons.people, // customers
        Icons.request_quote, // invoices
        Icons.spa, // services
        Icons.map_outlined, // floor plan
        Icons.insights, // report
        Icons.edit_note, // menu setup
        Icons.table_restaurant, // tables
        Icons.print, // printers
        Icons.badge, // staff
        Icons.settings, // settings
      ]) {
        final destination = find.descendant(of: find.byType(NavigationRail), matching: find.byIcon(icon));
        expect(destination, findsOneWidget, reason: '$icon');
        await tester.tap(destination);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$icon in ${language.code}');
        expect(Localizations.localeOf(tester.element(find.byType(NavigationRail))), language.locale);
      }
    });
  }
}
