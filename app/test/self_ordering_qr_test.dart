import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'self_ordering_settings_test.dart' show pumpSettings;
import 'support/app_harness.dart';
import 'support/recording_file_saver.dart';

/// QR code actions of the admin app (spec table-management, "Regenerate a
/// table's QR code", "Table QR codes PDF"; spec self-ordering, "Business QR
/// code", "Ordering monitor"; change self-ordering, task 6.3).
Future<AppHarness> startAdmin(WidgetTester tester, {required bool selfOrdering}) async {
  final app = AppHarness(tester);
  final b = app.backend;
  b.addStaff('boss', 'admin', '1111', displayName: 'Boss');
  b.addTable('12');
  b.addTable('14');
  (b.salon.settings['features'] as Map)['self-ordering'] = selfOrdering;
  await app.start();
  await app.login('boss', '1111');
  await tester.tap(find.text('Tables'));
  await tester.pumpAndSettle();
  return app;
}

void main() {
  testWidgets('table QR actions are hidden while self-ordering is off', (tester) async {
    await startAdmin(tester, selfOrdering: false);

    expect(find.byKey(const Key('tables-qr-download')), findsNothing);
    expect(find.byKey(const Key('table-qr-12')), findsNothing);
    expect(find.byKey(const Key('table-delete-12')), findsOneWidget);
  });

  testWidgets('downloads the QR code cards while self-ordering is on', (tester) async {
    final saver = RecordingFileSaver.install();
    final app = await startAdmin(tester, selfOrdering: true);

    await tester.tap(find.byKey(const Key('tables-qr-download')));
    await tester.pumpAndSettle();

    expect(app.backend.qrDownloads, 1);
    expect(saver.saved.single.name, 'Table-QR-codes.pdf');
    expect(saver.saved.single.mimeType, 'application/pdf');
  });

  testWidgets('regenerating a QR code asks for confirmation first', (tester) async {
    final app = await startAdmin(tester, selfOrdering: true);
    final id = app.backend.tables.firstWhere((t) => t['number'] == '12')['id'] as int;

    await tester.tap(find.byKey(const Key('table-qr-12')));
    await tester.pumpAndSettle();
    expect(find.text('New QR code for table 12?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(app.backend.qrRegenerated, isEmpty);

    await tester.tap(find.byKey(const Key('table-qr-12')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('table-qr-confirm')));
    await tester.pumpAndSettle();

    expect(app.backend.qrRegenerated, [id]);
    expect(find.text('Table 12 has a new QR code'), findsOneWidget);
  });

  group('ordering at the counter', () {
    void counter(dynamic b, {required bool selfOrdering, bool tables = false}) {
      final features = b.salon.settings['features'] as Map;
      features['tables'] = tables;
      features['stations'] = false;
      features['self-ordering'] = selfOrdering;
    }

    testWidgets('shows the business QR code and monitor only while self-ordering is on and tables are off',
        (tester) async {
      await pumpSettings(tester, setUp: (b) => counter(b, selfOrdering: false));
      expect(find.byKey(const Key('counter-ordering')), findsNothing);

      await pumpSettings(tester, setUp: (b) => counter(b, selfOrdering: true, tables: true));
      expect(find.byKey(const Key('counter-ordering')), findsNothing);

      await pumpSettings(tester, setUp: (b) => counter(b, selfOrdering: true));
      expect(find.byKey(const Key('counter-qr-download')), findsOneWidget);
      expect(find.byKey(const Key('counter-monitor-open')), findsOneWidget);
    });

    testWidgets('downloads the business QR code', (tester) async {
      final saver = RecordingFileSaver.install();
      final b = await pumpSettings(tester, setUp: (b) => counter(b, selfOrdering: true));

      await tester.tap(find.byKey(const Key('counter-qr-download')));
      await tester.pumpAndSettle();

      expect(b.salon.counterQrDownloads, 1);
      expect(saver.saved.single.name, 'Self-ordering-QR-code.pdf');
    });

    testWidgets('opens the ordering monitor', (tester) async {
      final opened = <Uri>[];
      await pumpSettings(tester,
          setUp: (b) => counter(b, selfOrdering: true), openUrl: (url) async {
            opened.add(url);
            return true;
          });

      await tester.tap(find.byKey(const Key('counter-monitor-open')));
      await tester.pumpAndSettle();

      expect(opened, [Uri.parse('https://sonne.example/order/?t=biztok&monitor=1')]);
    });
  });
}
