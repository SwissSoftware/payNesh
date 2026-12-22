import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/floorplan/floor_plan_view.dart';

import 'support/app_harness.dart';
import 'support/recording_file_saver.dart';
import 'support/phone.dart';

/// Spec floor-plan in the app (change add-floor-plan, groups 4 and 5).

bool isPhoneWidth(WidgetTester tester) => tester.view.physicalSize.width / tester.view.devicePixelRatio < 720;

Future<void> openSection(WidgetTester tester, IconData icon) async {
  await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.byIcon(icon)));
  await tester.pumpAndSettle();
}

void main() {
  group('waiter floor plan (task 4.1)', () {
    late AppHarness app;
    late int terrace, t12, t1;

    Future<void> start(WidgetTester tester, {bool tables = true}) async {
      app = AppHarness(tester);
      final b = app.backend;
      b.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
      if (!tables) (b.salon.settings['features'] as Map)['tables'] = false;
      terrace = b.addTableGroup('Terrace');
      t12 = b.addTable('12', name: 'Window');
      t1 = b.addTable('T1', groupId: terrace);
      await app.start();
      await app.login('anna', '4711');
    }

    testWidgets('waiter sees placed active tables and zones, not inactive ones', (tester) async {
      await start(tester);
      final b = app.backend;
      b.placeTable(t12, 4, 2, w: 2);
      b.placeTable(t1, 21, 1, shape: 'ROUND');
      final inactive = b.addTable('8', active: false);
      b.placeTable(inactive, 10, 10);
      b.placeZone(terrace, 20, 0, 10, 10);
      b.planElements.add({'kind': 'BAR', 'x': 0, 'y': 19, 'w': 6, 'h': 1, 'text': 'Bar'});

      await openSection(tester, Icons.map_outlined);

      expect(find.text('Floor plan'), findsWidgets);
      expect(find.byKey(const Key('plan-table-12')), findsOneWidget);
      expect(find.byKey(const Key('plan-table-T1')), findsOneWidget);
      expect(find.byKey(const Key('plan-table-8')), findsNothing);
      expect(find.descendant(of: find.byKey(Key('plan-zone-$terrace')), matching: find.text('Terrace')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('plan-element-0')), matching: find.text('Bar')), findsOneWidget);
      expect(find.byKey(const Key('plan-empty')), findsNothing);

      // Tapping a table does nothing: no dialog, no other screen.
      await tester.tap(find.byKey(const Key('plan-table-12')));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.byKey(const Key('plan-table-12')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty plan shows the message', (tester) async {
      await start(tester);

      await openSection(tester, Icons.map_outlined);

      expect(find.byKey(const Key('plan-empty')), findsOneWidget);
      expect(find.text('No floor plan has been set up yet.'), findsOneWidget);
    });

    testWidgets('refresh shows a changed plan', (tester) async {
      await start(tester);
      app.backend.placeTable(t12, 4, 2);
      await openSection(tester, Icons.map_outlined);
      expect(find.byKey(const Key('plan-table-T1')), findsNothing);

      app.backend.placeTable(t1, 21, 1);
      await tester.tap(find.byKey(const Key('plan-refresh')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('plan-table-T1')), findsOneWidget);
    });

    testWidgets('waiter exports on A4 (change export-floor-plan-pdf, task 4.1)', (tester) async {
      await start(tester);
      final saver = RecordingFileSaver.install();
      app.backend.placeTable(t12, 4, 2);
      await openSection(tester, Icons.map_outlined);

      await tester.tap(find.byKey(const Key('plan-export')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('plan-export-confirm')));
      await tester.pumpAndSettle();

      expect(app.backend.floorPlanPdfPapers, ['A4']);
      expect(saver.saved.single.name, 'Floor-plan.pdf');
      expect(find.text('Saved Floor-plan.pdf'), findsOneWidget);
    });

    testWidgets('nothing placed yet: no export (task 4.1)', (tester) async {
      await start(tester);

      await openSection(tester, Icons.map_outlined);

      expect(find.byKey(const Key('plan-empty')), findsOneWidget);
      expect(find.byKey(const Key('plan-export')), findsNothing);
      expect(find.byKey(const Key('plan-refresh')), findsOneWidget);
    });

    testWidgets('section hidden while tables are off', (tester) async {
      await start(tester, tables: false);

      expect(find.byIcon(Icons.map_outlined), findsNothing);
      expect(find.text('Floor plan'), findsNothing);
    });
  });
  group('admin plan editor', () {
    late AppHarness app;
    late int terrace, t12, t1;

    Future<void> start(WidgetTester tester, {double width = 1024}) async {
      app = AppHarness(tester);
      final b = app.backend;
      b.addStaff('boss', 'admin', '1111', displayName: 'Boss');
      b.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
      terrace = b.addTableGroup('Terrace');
      t12 = b.addTable('12', name: 'Window');
      t1 = b.addTable('T1', groupId: terrace);
      await app.start();
      await app.login('boss', '1111');
      await pumpPhone(tester, width, height: 800);
    }

    Future<void> openPlan(WidgetTester tester) async {
      if (isPhoneWidth(tester)) {
        await tester.tap(find.byKey(const Key('nav-more')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tables'));
      } else {
        await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.byIcon(Icons.table_restaurant)));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tables-view-plan')));
      await tester.pumpAndSettle();
    }

    /// The center of the cell [x], [y] on the editor canvas.
    Offset cell(WidgetTester tester, int x, int y) {
      final canvas = tester.getRect(find.byType(FloorPlanCanvas));
      final size = canvas.width / (tester.widget<FloorPlanCanvas>(find.byType(FloorPlanCanvas)).plan.width);
      return canvas.topLeft + Offset((x + 0.5) * size, (y + 0.5) * size);
    }

    Future<void> dragTo(WidgetTester tester, Finder source, Offset target) async {
      final gesture = await tester.startGesture(tester.getCenter(source));
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      await gesture.moveTo(target);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, String key, {int times = 1}) async {
      for (var i = 0; i < times; i++) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
      }
    }

    // --- task 5.1

    testWidgets('on a phone the plan is read-only with a hint', (tester) async {
      await start(tester, width: 400);
      app.backend.placeTable(t12, 4, 2);
      await openPlan(tester);

      expect(find.byKey(const Key('plan-phone-hint')), findsOneWidget);
      expect(find.byKey(const Key('plan-table-12')), findsOneWidget);
      for (final key in ['plan-side-panel', 'plan-save', 'plan-discard', 'plan-unplaced-T1', 'plan-add-wall']) {
        expect(find.byKey(Key(key)), findsNothing, reason: key);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('on a tablet the editor is shown', (tester) async {
      await start(tester);
      await openPlan(tester);

      expect(find.byKey(const Key('plan-phone-hint')), findsNothing);
      expect(find.byKey(const Key('plan-side-panel')), findsOneWidget);
      expect(find.byKey(const Key('plan-unplaced-12')), findsOneWidget);
      expect(find.byKey(const Key('plan-unplaced-T1')), findsOneWidget);
      for (final kind in ['wall', 'bar', 'entrance', 'label']) {
        expect(find.byKey(Key('plan-add-$kind')), findsOneWidget);
      }
      expect(find.byKey(Key('plan-zone-source-$terrace')), findsOneWidget);
      expect(tester.widget<FloorPlanCanvas>(find.byType(FloorPlanCanvas)).plan.width, 30);
      expect(tester.takeException(), isNull);
    });

    // --- task 5.3

    testWidgets('place table 12, make it round, and remove it again', (tester) async {
      await start(tester);
      await openPlan(tester);

      await dragTo(tester, find.byKey(const Key('plan-unplaced-12')), cell(tester, 4, 2));

      expect(find.byKey(const Key('plan-table-12')), findsOneWidget);
      expect(find.byKey(const Key('plan-unplaced-12')), findsNothing);
      expect(tester.widget<Text>(find.byKey(const Key('plan-x-value'))).data, '4');
      expect(tester.widget<Text>(find.byKey(const Key('plan-y-value'))).data, '2');

      await tap(tester, 'plan-shape-round');
      final decoration = tester
          .widget<DecoratedBox>(find.descendant(of: find.byKey(const Key('plan-table-12')), matching: find.byType(DecoratedBox)).first)
          .decoration as ShapeDecoration;
      expect(decoration.shape, isA<OvalBorder>());

      await tap(tester, 'plan-remove');
      expect(find.byKey(const Key('plan-table-12')), findsNothing);
      expect(find.byKey(const Key('plan-unplaced-12')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('add a bar counter with text and draw the zone of Terrace', (tester) async {
      await start(tester);
      await openPlan(tester);

      await dragTo(tester, find.byKey(const Key('plan-add-bar')), cell(tester, 0, 19));
      expect(find.byKey(const Key('plan-element-0')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('plan-w-value'))).data, '6');
      await tester.enterText(find.byKey(const Key('plan-text')), 'Bar');
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byKey(const Key('plan-element-0')), matching: find.text('Bar')), findsOneWidget);

      await dragTo(tester, find.byKey(Key('plan-zone-source-$terrace')), cell(tester, 20, 0));
      expect(find.byKey(Key('plan-zone-source-$terrace')), findsNothing);
      expect(find.descendant(of: find.byKey(Key('plan-zone-$terrace')), matching: find.text('Terrace')), findsOneWidget);
      await tap(tester, 'plan-w-inc', times: 4);
      await tap(tester, 'plan-h-inc', times: 6);
      expect(tester.widget<Text>(find.byKey(const Key('plan-w-value'))).data, '10');
      expect(tester.widget<Text>(find.byKey(const Key('plan-h-value'))).data, '10');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a selected table can be dragged and resized on the plan', (tester) async {
      await start(tester);
      app.backend.placeTable(t12, 4, 2, w: 2, h: 2);
      await openPlan(tester);

      await tester.tap(find.byKey(const Key('plan-table-12')));
      await tester.pumpAndSettle();
      await tester.drag(find.byKey(const Key('plan-table-12')), cell(tester, 10, 6) - cell(tester, 4, 2));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const Key('plan-x-value'))).data, '10');
      expect(tester.widget<Text>(find.byKey(const Key('plan-y-value'))).data, '6');

      // Far enough to pass the pan slop at this scale.
      await tester.drag(find.byKey(const Key('plan-resize-handle')), cell(tester, 4, 3) - cell(tester, 0, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const Key('plan-w-value'))).data, '6');
      expect(tester.widget<Text>(find.byKey(const Key('plan-h-value'))).data, '5');
      expect(tester.widget<Text>(find.byKey(const Key('plan-x-value'))).data, '10');
    });

    // --- change export-floor-plan-pdf, task 4.2

    IconButton exportButton(WidgetTester tester) => tester.widget<IconButton>(
        find.descendant(of: find.byKey(const Key('plan-export')), matching: find.byType(IconButton)));

    testWidgets('admin exports on A2', (tester) async {
      await start(tester);
      final saver = RecordingFileSaver.install();
      app.backend.placeTable(t12, 4, 2);
      await openPlan(tester);

      await tester.tap(find.byKey(const Key('plan-export')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('plan-export-a2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('plan-export-confirm')));
      await tester.pumpAndSettle();

      expect(app.backend.floorPlanPdfPapers, ['A2']);
      expect(saver.saved.single.name, 'Floor-plan.pdf');
    });

    testWidgets('admin on a phone can export the read-only plan', (tester) async {
      await start(tester, width: 400);
      app.backend.placeTable(t12, 4, 2);
      await openPlan(tester);

      expect(find.byKey(const Key('plan-phone-hint')), findsOneWidget);
      expect(exportButton(tester).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('no export while nothing is placed', (tester) async {
      await start(tester);
      await openPlan(tester);

      expect(find.byKey(const Key('plan-export')), findsNothing);
    });

    testWidgets('unsaved changes disable the export until saved', (tester) async {
      await start(tester);
      app.backend.placeTable(t12, 4, 2);
      await openPlan(tester);
      expect(exportButton(tester).onPressed, isNotNull);

      await tester.tap(find.byKey(const Key('plan-table-12')));
      await tester.pumpAndSettle();
      await tap(tester, 'plan-x-inc');
      expect(exportButton(tester).onPressed, isNull);
      expect(exportButton(tester).tooltip, 'Save the plan first');

      await tap(tester, 'plan-save');
      expect(exportButton(tester).onPressed, isNotNull);
      expect(exportButton(tester).tooltip, 'Export PDF');
    });

    testWidgets('inactive placed tables are shown faded in the editor', (tester) async {
      await start(tester);
      final inactive = app.backend.addTable('8', active: false);
      app.backend.placeTable(inactive, 1, 1);
      await openPlan(tester);

      expect(
        find.descendant(of: find.byKey(const Key('plan-table-8')), matching: find.byType(Opacity)),
        findsOneWidget,
      );
    });

    // --- task 5.4

    testWidgets('save sends one PUT with all changes', (tester) async {
      await start(tester);
      app.backend
        ..placeTable(t12, 4, 2)
        ..placeTable(t1, 21, 1);
      await openPlan(tester);
      expect(tester.widget<FilledButton>(find.byKey(const Key('plan-save'))).onPressed, isNull);

      await tester.tap(find.byKey(const Key('plan-table-12')));
      await tester.pumpAndSettle();
      await tap(tester, 'plan-x-inc', times: 2);
      await tester.tap(find.byKey(const Key('plan-table-T1')));
      await tester.pumpAndSettle();
      await tap(tester, 'plan-y-inc');
      await dragTo(tester, find.byKey(const Key('plan-add-wall')), cell(tester, 0, 0));
      await tap(tester, 'plan-save');

      final saves = app.backend.floorPlanSaves;
      expect(saves, hasLength(1));
      expect(saves.single['tables'], [
        {'id': t12, 'x': 6, 'y': 2, 'w': 1, 'h': 1, 'shape': 'RECT'},
        {'id': t1, 'x': 21, 'y': 2, 'w': 1, 'h': 1, 'shape': 'RECT'},
      ]);
      expect(saves.single['elements'], [
        {'kind': 'WALL', 'x': 0, 'y': 0, 'w': 6, 'h': 1, 'text': null},
      ]);
      expect(find.text('Floor plan saved'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('plan-save'))).onPressed, isNull);
    });

    testWidgets('a server field error keeps the draft and names the table', (tester) async {
      await start(tester);
      app.backend
        ..planWidth = 40
        ..placeTable(t12, 35, 2);
      await openPlan(tester);

      await tester.enterText(find.byKey(const Key('plan-width')), '30');
      await tester.pumpAndSettle();
      await tap(tester, 'plan-save');

      expect(find.byKey(const Key('plan-save-error')), findsOneWidget);
      expect(find.textContaining('Table 12'), findsWidgets);
      expect(app.backend.planWidth, 40);
      // The draft keeps the change and the table is selected.
      expect(tester.widget<FilledButton>(find.byKey(const Key('plan-save'))).onPressed, isNotNull);
      expect(find.descendant(of: find.byKey(const Key('plan-properties')), matching: find.text('Table 12')),
          findsOneWidget);
    });

    testWidgets('switching to List with changes asks; Stay keeps them', (tester) async {
      await start(tester);
      app.backend.placeTable(t12, 4, 2);
      await openPlan(tester);
      await tester.tap(find.byKey(const Key('plan-table-12')));
      await tester.pumpAndSettle();
      await tap(tester, 'plan-x-inc');

      await tap(tester, 'tables-view-list');
      expect(find.text('Discard changes?'), findsOneWidget);
      await tap(tester, 'plan-leave-stay');
      expect(find.byKey(const Key('plan-side-panel')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('plan-x-value'))).data, '5');

      // Leaving the section asks too.
      await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.byIcon(Icons.badge)));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tap(tester, 'plan-leave-stay');
      expect(find.byKey(const Key('plan-side-panel')), findsOneWidget);

      await tap(tester, 'tables-view-list');
      await tap(tester, 'plan-leave-discard');
      expect(find.byKey(const Key('plan-side-panel')), findsNothing);
      expect(find.byKey(const Key('table-add')), findsOneWidget);
      expect(app.backend.floorPlanSaves, isEmpty);
    });

    testWidgets('switching without changes does not ask', (tester) async {
      await start(tester);
      await openPlan(tester);

      await tap(tester, 'tables-view-list');

      expect(find.text('Discard changes?'), findsNothing);
      expect(find.byKey(const Key('table-add')), findsOneWidget);
    });

    // --- task 5.5

    testWidgets('a waiter sees the layout the admin saved', (tester) async {
      await start(tester);
      await openPlan(tester);
      await dragTo(tester, find.byKey(const Key('plan-unplaced-12')), cell(tester, 4, 2));
      await dragTo(tester, find.byKey(const Key('plan-unplaced-T1')), cell(tester, 22, 2));
      await dragTo(tester, find.byKey(Key('plan-zone-source-$terrace')), cell(tester, 20, 0));
      await dragTo(tester, find.byKey(const Key('plan-add-wall')), cell(tester, 0, 0));
      await tap(tester, 'plan-save');
      final admin = {
        for (final key in ['plan-table-12', 'plan-table-T1', 'plan-zone-$terrace', 'plan-element-0'])
          key: tester.getRect(find.byKey(Key(key))),
      };
      final canvas = tester.getRect(find.byType(FloorPlanCanvas));

      await app.logout();
      await app.login('anna', '4711');
      await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.byIcon(Icons.map_outlined)));
      await tester.pumpAndSettle();

      final waiterCanvas = tester.getRect(find.byType(FloorPlanCanvas));
      for (final MapEntry(:key, value: rect) in admin.entries) {
        final waiter = tester.getRect(find.byKey(Key(key)));
        // Same place relative to the plan, whatever the scale.
        Offset relative(Rect r, Rect c) => Offset((r.left - c.left) / c.width, (r.top - c.top) / c.height);
        expect(relative(waiter, waiterCanvas).dx, closeTo(relative(rect, canvas).dx, 0.01), reason: key);
        expect(relative(waiter, waiterCanvas).dy, closeTo(relative(rect, canvas).dy, 0.01), reason: key);
      }
    });
  });
}
