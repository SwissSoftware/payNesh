import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/floorplan/floor_plan_models.dart';
import 'package:paynesh_pos/floorplan/floor_plan_view.dart';
import 'package:paynesh_pos/l10n/language.dart';
import 'package:paynesh_pos/menu/menu_browser.dart' show itemFillColors;

/// The shared plan view (change add-floor-plan, task 3.2; design D3, D4).
void main() {
  const terrace = 7;
  const plan = FloorPlanData(
    width: 30,
    height: 20,
    tables: [
      PlanTable(id: 1, number: '12', name: 'Window', rect: PlanRect(4, 2, 2, 1)),
      PlanTable(id: 2, number: 'T1', groupId: terrace, rect: PlanRect(21, 1, 2, 2), shape: PlanShape.round),
    ],
    zones: [PlanZone(groupId: terrace, name: 'Terrace', rect: PlanRect(20, 0, 10, 10))],
    elements: [
      PlanElement(kind: PlanElementKind.bar, rect: PlanRect(0, 19, 6, 1), text: 'Bar'),
      PlanElement(kind: PlanElementKind.wall, rect: PlanRect(0, 0, 20, 1)),
      PlanElement(kind: PlanElementKind.entrance, rect: PlanRect(12, 19, 2, 1)),
      PlanElement(kind: PlanElementKind.label, rect: PlanRect(8, 8, 4, 1), text: 'Kitchen'),
    ],
  );

  Future<ThemeData> pump(WidgetTester tester, {double width = 1024}) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final theme = ThemeData();
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: FloorPlanView(plan: plan)),
    ));
    await tester.pumpAndSettle();
    return theme;
  }

  ShapeDecoration tableDecoration(WidgetTester tester, String number) => tester
      .widget<DecoratedBox>(find.descendant(of: find.byKey(Key('plan-table-$number')), matching: find.byType(DecoratedBox)).first)
      .decoration as ShapeDecoration;

  testWidgets('tables show number and name', (tester) async {
    await pump(tester);

    expect(find.descendant(of: find.byKey(const Key('plan-table-12')), matching: find.text('12')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('plan-table-12')), matching: find.text('Window')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('plan-table-T1')), matching: find.text('T1')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Table 12')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('round and rectangular tables', (tester) async {
    await pump(tester);

    expect(tableDecoration(tester, 'T1').shape, isA<OvalBorder>());
    expect(tableDecoration(tester, '12').shape, isA<RoundedRectangleBorder>());
  });

  testWidgets('grouped table uses its group color, ungrouped the neutral color', (tester) async {
    final theme = await pump(tester);

    expect(tableDecoration(tester, 'T1').color, itemFillColors[terrace % itemFillColors.length]);
    expect(tableDecoration(tester, '12').color, theme.colorScheme.surfaceContainerHighest);
  });

  testWidgets('zone shows the group name; decoration is drawn', (tester) async {
    await pump(tester);

    expect(find.descendant(of: find.byKey(const Key('plan-zone-$terrace')), matching: find.text('Terrace')),
        findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('plan-element-0')), matching: find.text('Bar')), findsOneWidget);
    expect(find.byKey(const Key('plan-element-1')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('plan-element-2')), matching: find.byIcon(Icons.door_front_door_outlined)),
        findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('plan-element-3')), matching: find.text('Kitchen')), findsOneWidget);
  });

  testWidgets('the whole plan fits a phone screen and can be zoomed', (tester) async {
    await pump(tester, width: 360);

    final viewer = tester.getRect(find.byKey(const Key('plan-viewer')));
    final zone = tester.getRect(find.byKey(const Key('plan-zone-$terrace')));
    expect(viewer.contains(zone.topLeft) && viewer.contains(zone.bottomRight - const Offset(1, 1)), isTrue);
    expect(tester.widget<InteractiveViewer>(find.byKey(const Key('plan-viewer'))).maxScale, 4);
    expect(tester.takeException(), isNull);
  });
}
