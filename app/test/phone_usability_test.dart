import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/l10n/language.dart';
import 'package:paynesh_pos/orders/order_screen.dart';

import 'support/app_harness.dart';
import 'support/phone.dart';
import 'support/table_picker.dart';

/// Spec phone-usability across the main phone screens (change
/// phone-friendly-ui, design D5): 48 px tap targets, labelled targets, no text
/// below 14 px, and no overflow, on 360 and 390 px phones at 100 % and 130 %
/// text.

class _Setup {
  late AppHarness app;
  late int pasta, cola;
  late Map<String, dynamic> order;
}

Future<_Setup> _start(
  WidgetTester tester,
  Size size,
  double scale, {
  bool admin = false,
  bool trial = false,
  bool selfOrdering = false,
  AppLanguage language = AppLanguage.en,
}) async {
  final s = _Setup()..app = AppHarness(tester);
  final b = s.app.backend;
  if (trial) {
    b.license = {
      'plan': 'trial',
      'validUntil': '2027-03-31',
      'remainingDays': 90,
      'licenseUrl': 'https://paynesh.test/licence?b=baeren&t=abc',
    };
  }
  b.language = language.code;
  if (selfOrdering) (b.salon.settings['features'] as Map)['self-ordering'] = true;
  b.salon.settings = {...b.salon.settings, 'language': language.code};
  b.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
  b.addStaff('boss', 'admin', '1111', displayName: 'Boss');
  final terrace = b.addTableGroup('Terrace');
  b
    ..addTable('1', groupId: terrace)
    ..addTable('12', name: 'Window', groupId: terrace)
    ..addTable('3');
  s.pasta = b.addItem(
    b.addCategory('Pasta'),
    'Spaghetti Carbonara grande',
    '24.00',
  );
  s.cola = b.addItem(b.addCategory('Drinks'), 'Cola', '4.50');
  await s.app.start();
  await s.app.login(admin ? 'boss' : 'anna', admin ? '1111' : '4711');
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await pumpPhone(tester, size.width, height: size.height);
  s.order = b.addSentOrder('12', b.staff.first, [(s.pasta, 12), (s.cola, 1)]);
  b.addTicket(s.order, status: 'failed', error: 'paper end');
  return s;
}

Future<void> _expectUsable(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  expectMinFontSize(tester, 14);
  expect(tester.takeException(), isNull);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// A restaurant with `customers` on (and `tables` unless [tables] is false),
/// tables "12" ("Terrace window", group "Row 2") and "TERRACE10", Cola at
/// 4.50, a Party menu at 1185.00, and customer Laura Meier (change
/// denser-order-product-grid).
class _Bar {
  late AppHarness app;
  late int cola, party, laura;
}

Future<_Bar> _startBar(
  WidgetTester tester, {
  bool tables = true,
  double width = 360,
}) async {
  final s = _Bar()..app = AppHarness(tester);
  final b = s.app.backend;
  b.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
  b.salon.settings = {
    ...b.salon.settings,
    'features': {
      ...(b.salon.settings['features'] as Map),
      'tables': tables,
      'customers': true,
    },
  };
  final row2 = b.addTableGroup('Row 2');
  b
    ..addTable('12', name: 'Terrace window', groupId: row2)
    ..addTable('TERRACE10');
  final drinks = b.addCategory('Drinks');
  s.cola = b.addItem(drinks, 'Cola', '4.50');
  s.party = b.addItem(drinks, 'Party', '1185.00');
  s.laura = b.salon.addCustomer('Laura', 'Meier');
  await s.app.start();
  await s.app.login('anna', '4711');
  await pumpPhone(tester, width);
  return s;
}

Finder _chip() => find.byKey(const Key('table-chip'));
Finder _customerButton() => find.byKey(const Key('order-customer-button'));

Color _errorColor(WidgetTester tester) =>
    Theme.of(tester.element(find.byKey(const Key('order-panel'))))
        .colorScheme
        .error;

void main() {
  // English, and French as the longest language (change
  // add-multilanguage-support, task 7.2).
  for (final language in const [AppLanguage.en, AppLanguage.fr]) {
    for (final size in const [Size(360, 780), Size(390, 844)]) {
      for (final scale in const [1.0, 1.3]) {
        final variant =
            '${language.code}: ${size.width.toInt()} px at ${(scale * 100).round()} % text';
        final l10n = lookupAppLocalizations(language.locale);

        group(variant, () {
          testWidgets('order screen with an expanded long line', (
            tester,
          ) async {
            final semantics = tester.ensureSemantics();
            final s = await _start(tester, size, scale, language: language);
            await enterTable(tester, '12');
            await _tap(tester, find.byKey(Key('menu-tile-${s.pasta}')));
            await _tap(tester, find.byKey(const Key('order-expand')));
            for (var i = 0; i < 11; i++) {
              await tester.tap(find.byKey(const Key('line-inc-0')));
              await tester.pump();
            }
            await tester.pumpAndSettle();

            expect(
              tester.widget<Text>(find.byKey(const Key('line-qty-0'))).data,
              '12',
            );
            await _expectUsable(tester);
            semantics.dispose();
          });

          testWidgets('table picker', (tester) async {
            final semantics = tester.ensureSemantics();
            await _start(tester, size, scale, language: language);
            await openPicker(tester);

            expect(pickerOpen(), isTrue);
            await _expectUsable(tester);
            semantics.dispose();
          });

          testWidgets('order details with a ticket', (tester) async {
            final semantics = tester.ensureSemantics();
            final s = await _start(tester, size, scale, language: language);
            // The phone bar is icon-only; its names are tooltips.
            await _tap(
              tester,
              find.descendant(
                of: find.byType(NavigationBar),
                matching: find.byTooltip(l10n.homeSectionHistory),
              ),
            );
            final row = find.byKey(Key('history-order-${s.order['id']}'));
            await tester.ensureVisible(row);
            await tester.pumpAndSettle();
            // The title: with 130 % text the row can be taller than the list.
            await _tap(
              tester,
              find.descendant(of: row, matching: find.byType(Wrap)).first,
            );

            final ticket = find.byKey(
              Key('ticket-${s.order['tickets'][0]['id']}'),
            );
            await tester.scrollUntilVisible(
              ticket,
              100,
              scrollable: find.byType(Scrollable).last,
            );
            await tester.pumpAndSettle();
            expect(
              find.descendant(
                of: ticket,
                matching: find.text(l10n.orderReprint),
              ),
              findsOneWidget,
            );
            await _expectUsable(tester);
            semantics.dispose();
          });

          testWidgets('settings', (tester) async {
            final semantics = tester.ensureSemantics();
            await _start(tester, size, scale, admin: true, language: language);
            await _tap(tester, find.byKey(const Key('nav-more')));
            await _tap(tester, find.text(l10n.homeSectionSettings));

            await _expectUsable(tester);
            semantics.dispose();
          });

          // Change collapsible-table-groups, task 2.5: the toolbar with
          // "Collapse all" and the QR button still fits.
          testWidgets('admin tables with self-ordering', (tester) async {
            final semantics = tester.ensureSemantics();
            final s = await _start(tester, size, scale, admin: true, selfOrdering: true, language: language);
            await _tap(tester, find.byKey(const Key('nav-more')));
            await _tap(tester, find.text(l10n.homeSectionTables));

            expect(find.byKey(const Key('tables-collapse-all')), findsOneWidget);
            expect(find.byKey(const Key('tables-qr-download')), findsOneWidget);
            // Change phone-table-group-header, task 2.1: the count of
            // "Terrace" stays on one line next to the name.
            final terrace = s.app.backend.tableGroups.single['id'];
            final count = find.byKey(Key('group-count-$terrace'));
            expect(tester.widget<Text>(count).data, l10n.adminTablesCount(2));
            final paragraph = tester.renderObject<RenderParagraph>(
                find.descendant(of: count, matching: find.byType(RichText)));
            expect(paragraph.didExceedMaxLines, isFalse);
            expect(paragraph.size.width,
                greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity) - 0.5));
            final name = tester.getRect(find.descendant(
                of: find.byKey(Key('group-$terrace')), matching: find.text('Terrace')));
            expect(tester.getRect(count).center.dy, inInclusiveRange(name.top, name.bottom));
            await _expectUsable(tester);
            await _tap(tester, find.byKey(const Key('tables-collapse-all')));
            await _expectUsable(tester);

            // Change fix-phone-table-selection-overflow, task 2.1: selection
            // mode fits too.
            await _tap(tester, find.byKey(const Key('table-select')));
            await _tap(tester, find.byKey(Key('group-check-$terrace')));
            expect(find.text(l10n.adminTablesSelected(2)), findsOneWidget);
            for (final target in [
              find.text(l10n.adminTablesSelectHint),
              find.byKey(const Key('tables-selected-count')),
              find.byKey(const Key('table-select-cancel')),
              find.byKey(const Key('table-delete-selected')),
            ]) {
              final r = tester.getRect(target);
              expect(r.left, greaterThanOrEqualTo(0), reason: '$target');
              expect(r.right, lessThanOrEqualTo(size.width), reason: '$target');
            }
            await _expectUsable(tester);
            semantics.dispose();
          });

          // Change add-floor-plan, task 4.2: the plan fits, and the section
          // sits in the waiter's bar but in "More" when the bar is full.
          testWidgets('floor plan', (tester) async {
            final semantics = tester.ensureSemantics();
            final s = await _start(tester, size, scale, language: language);
            final b = s.app.backend;
            final terrace = b.tableGroups.single['id'] as int;
            b.placeTable(b.tables[1]['id'] as int, 21, 1, w: 2);
            b.placeTable(b.tables[2]['id'] as int, 4, 2);
            b.placeZone(terrace, 20, 0, 10, 10);
            b.planElements.add({'kind': 'BAR', 'x': 0, 'y': 19, 'w': 6, 'h': 1, 'text': 'Bar'});
            await _tap(
              tester,
              find.descendant(
                of: find.byType(NavigationBar),
                matching: find.byTooltip(l10n.homeSectionFloorPlan),
              ),
            );

            expect(find.byKey(const Key('plan-table-12')), findsOneWidget);
            expect(find.byKey(Key('plan-zone-$terrace')), findsOneWidget);
            await _expectUsable(tester);
            semantics.dispose();
          });

          testWidgets('floor plan in "More" when the bar is full', (tester) async {
            final semantics = tester.ensureSemantics();
            await _start(tester, size, scale, admin: true, language: language);
            expect(
              find.descendant(
                of: find.byType(NavigationBar),
                matching: find.byTooltip(l10n.homeSectionFloorPlan),
              ),
              findsNothing,
            );
            await _tap(tester, find.byKey(const Key('nav-more')));
            await _tap(tester, find.text(l10n.homeSectionFloorPlan));

            expect(find.byKey(const Key('plan-empty')), findsOneWidget);
            await _expectUsable(tester);
            semantics.dispose();
          });

          // Change add-registration-and-trial, task 8.4.
          testWidgets('trial hint above the order screen', (tester) async {
            final semantics = tester.ensureSemantics();
            await _start(tester, size, scale, admin: true, trial: true, language: language);

            final banner = tester.getRect(find.byKey(const Key('trial-banner')));
            final button = tester.getRect(find.byKey(const Key('trial-request-license')));
            expect(banner.top, tester.getRect(find.byType(AppBar)).bottom);
            expect(banner.contains(button.topLeft) && banner.contains(button.bottomRight - const Offset(1, 1)), isTrue);
            expect(
              tester.getRect(find.byType(OrderScreen)).top,
              greaterThanOrEqualTo(banner.bottom),
            );
            await _expectUsable(tester);
            semantics.dispose();
          });
        });
      }
    }
  }

  group('collapsed order bar', () {
    // Change denser-order-product-grid: spec order-taking, "Chosen table always
    // visible" and "Collapsible order on phones", and phone-usability.
    testWidgets(
      'shows the table chip instead of the table line and customer field',
      (tester) async {
        final s = await _startBar(tester);
        expect(_chip(), findsOneWidget);
        expect(tableChipLabel(tester), 'Table?');
        expect(find.byKey(const Key('table-line')), findsNothing);
        expect(find.byKey(const Key('order-customer')), findsNothing);
        expect(_customerButton(), findsOneWidget);

        // The chip opens the picker without expanding the order.
        await _tap(tester, _chip());
        expect(tableSheet(), findsOneWidget);
        await tester.tap(find.byKey(const Key('table-chip-12')));
        await tester.pumpAndSettle();
        expect(pickerOpen(), isFalse);
        expect(tableChipLabel(tester), '12');
        expect(find.byKey(const Key('table-line')), findsNothing);
        await _tap(tester, find.byKey(Key('menu-tile-${s.cola}')));
        expect(find.byKey(const Key('draft-lines')), findsNothing);

        // Expanded: the full table line and the customer field again.
        await _tap(tester, find.byKey(const Key('order-expand')));
        expect(tableLineLabel(tester), 'Table 12 · Terrace window · Row 2');
        expect(find.byKey(const Key('order-customer')), findsOneWidget);
        expect(_chip(), findsNothing);
        expect(_customerButton(), findsNothing);
        expect(find.byKey(const Key('draft-lines')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('the customer button picks a customer and stays collapsed', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final s = await _startBar(tester);
      IconButton button() => tester.widget<IconButton>(_customerButton());
      expect((button().icon as Icon).icon, Icons.person_outline);
      expect(button().tooltip, 'Choose a customer');

      await _tap(tester, _customerButton());
      await _tap(tester, find.byKey(Key('picker-customer-${s.laura}')));

      expect(find.byKey(const Key('draft-lines')), findsNothing);
      expect(find.byKey(const Key('order-customer')), findsNothing);
      expect((button().icon as Icon).icon, Icons.person);
      expect(button().tooltip, 'Customer: Laura Meier');
      expect(find.bySemanticsLabel('Customer: Laura Meier'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a missing required customer is shown while collapsed', (
      tester,
    ) async {
      final s = await _startBar(tester, tables: false);
      expect(_chip(), findsNothing);
      await _tap(tester, find.byKey(Key('menu-tile-${s.cola}')));
      await _tap(tester, find.byKey(const Key('order-send')));

      expect(s.app.backend.orders, isEmpty);
      expect(find.byKey(const Key('customer-error')), findsOneWidget);
      expect(
        tester.widget<IconButton>(_customerButton()).color,
        _errorColor(tester),
      );
      expect(find.byKey(const Key('draft-lines')), findsNothing);
    });

    testWidgets('a missing table opens the picker and marks the chip', (
      tester,
    ) async {
      final s = await _startBar(tester);
      await _tap(tester, find.byKey(Key('menu-tile-${s.cola}')));
      await _tap(tester, find.byKey(const Key('order-send')));

      expect(s.app.backend.orders, isEmpty);
      expect(pickerOpen(), isTrue);
      expect(
        tester.widget<ActionChip>(_chip()).side?.color,
        _errorColor(tester),
      );
    });

    testWidgets(
      'fits a 360 px phone with a long table, a customer, and a large total',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final s = await _startBar(tester);
        await enterTable(tester, 'TERRACE10');
        await _tap(tester, _customerButton());
        await _tap(tester, find.byKey(Key('picker-customer-${s.laura}')));
        await _tap(tester, find.byKey(Key('menu-tile-${s.party}')));
        for (var i = 0; i < 11; i++) {
          await tester.tap(find.byKey(Key('menu-tile-${s.cola}')));
          await tester.pump();
        }
        await tester.pumpAndSettle();

        expect(
          tester.widget<Text>(find.byKey(const Key('order-total'))).data,
          '1234.50 CHF',
        );
        final screen = Offset.zero & tester.view.physicalSize;
        final expand = find.byKey(const Key('order-expand'));
        for (final finder in [
          _chip(),
          _customerButton(),
          find.byKey(const Key('order-total')),
          find.descendant(of: expand, matching: find.byIcon(Icons.expand_less)),
        ]) {
          final rect = tester.getRect(finder);
          expect(
            screen.contains(rect.topLeft) &&
                screen.contains(rect.bottomRight - const Offset(1, 1)),
            isTrue,
            reason: '$finder is visible',
          );
        }
        expect(tableChipLabel(tester), 'TERRACE10');
        expect(
          fontSizeOf(tester, find.byKey(const Key('table-chip-label'))),
          greaterThanOrEqualTo(16),
        );
        expect(
          fontSizeOf(tester, find.byKey(const Key('order-total'))),
          greaterThanOrEqualTo(16),
        );
        expect(tester.getSize(_chip()).height, greaterThanOrEqualTo(48));
        await _expectUsable(tester);
        semantics.dispose();
      },
    );
  });
}
