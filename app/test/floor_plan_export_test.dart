import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:paynesh_pos/api/api_client.dart';
import 'package:paynesh_pos/auth/token_store.dart';
import 'package:paynesh_pos/floorplan/floor_plan_api.dart';
import 'package:paynesh_pos/floorplan/floor_plan_export.dart';
import 'package:paynesh_pos/l10n/app_localizations.dart';

import 'support/recording_file_saver.dart';

/// The export button and paper dialog (change export-floor-plan-pdf, task 3.3).
void main() {
  late List<String?> papers;
  late RecordingFileSaver saver;

  Future<void> pump(WidgetTester tester, {String? error, bool saveFirst = false}) async {
    papers = [];
    saver = RecordingFileSaver.install();
    final api = FloorPlanApi(ApiClient(
      baseUrl: 'http://backend',
      tokenStore: InMemoryTokenStore()..token = 't',
      httpClient: MockClient((r) async {
        papers.add(r.url.queryParameters['paper']);
        if (error != null) {
          return http.Response(jsonEncode({'status': 409, 'detail': error}), 409,
              headers: {'content-type': 'application/problem+json'});
        }
        return http.Response.bytes([37, 80, 68, 70], 200,
            headers: {'content-disposition': 'attachment; filename="Floor-plan.pdf"'});
      }),
    ));
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Center(child: FloorPlanExportButton(api: api, saveFirst: saveFirst))),
    ));
  }

  Future<void> openDialog(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('plan-export')));
    await tester.pumpAndSettle();
  }

  testWidgets('confirming without a change exports on A4', (tester) async {
    await pump(tester);
    await openDialog(tester);

    expect(find.text('Export floor plan'), findsOneWidget);
    expect(find.text('Paper size'), findsOneWidget);
    expect(find.byKey(const Key('plan-export-a3')), findsOneWidget);
    await tester.tap(find.byKey(const Key('plan-export-confirm')));
    await tester.pumpAndSettle();

    expect(papers, ['A4']);
    expect(saver.saved.single.name, 'Floor-plan.pdf');
    expect(find.text('Saved Floor-plan.pdf'), findsOneWidget);
  });

  testWidgets('choosing A2 exports on A2', (tester) async {
    await pump(tester);
    await openDialog(tester);

    await tester.tap(find.byKey(const Key('plan-export-a2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plan-export-confirm')));
    await tester.pumpAndSettle();

    expect(papers, ['A2']);
  });

  testWidgets('cancelling exports nothing', (tester) async {
    await pump(tester);
    await openDialog(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(papers, isEmpty);
    expect(saver.saved, isEmpty);
  });

  testWidgets('an API error shows its message', (tester) async {
    await pump(tester, error: 'Tables are switched off');
    await openDialog(tester);

    await tester.tap(find.byKey(const Key('plan-export-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Tables are switched off'), findsOneWidget);
    expect(saver.saved, isEmpty);
  });

  testWidgets('with unsaved changes it is disabled with a hint', (tester) async {
    await pump(tester, saveFirst: true);

    final button = tester.widget<IconButton>(
        find.descendant(of: find.byKey(const Key('plan-export')), matching: find.byType(IconButton)));
    expect(button.onPressed, isNull);
    expect(button.tooltip, 'Save the plan first');
  });
}
