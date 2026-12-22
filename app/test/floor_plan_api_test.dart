import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:paynesh_pos/api/api_client.dart';
import 'package:paynesh_pos/auth/token_store.dart';
import 'package:paynesh_pos/floorplan/floor_plan_api.dart';
import 'package:paynesh_pos/floorplan/floor_plan_models.dart';

import 'support/recording_file_saver.dart';

/// Change add-floor-plan, task 3.1; change export-floor-plan-pdf, task 3.2.
void main() {
  final planJson = {
    'width': 40,
    'height': 25,
    'tables': [
      {'id': 1, 'number': '12', 'name': 'Window', 'groupId': null, 'x': 4, 'y': 2, 'w': 2, 'h': 1, 'shape': 'RECT'},
      {'id': 2, 'number': 'T1', 'name': null, 'groupId': 7, 'active': false, 'x': 21, 'y': 1, 'w': 1, 'h': 1, 'shape': 'ROUND'},
    ],
    'zones': [
      {'groupId': 7, 'name': 'Terrace', 'x': 20, 'y': 0, 'w': 10, 'h': 10},
    ],
    'elements': [
      {'id': 3, 'kind': 'BAR', 'x': 0, 'y': 24, 'w': 6, 'h': 1, 'text': 'Bar'},
      {'id': 4, 'kind': 'SOFA', 'x': 0, 'y': 0, 'w': 1, 'h': 1, 'text': null},
    ],
  };

  test('a plan with tables, zones, and elements parses', () {
    final plan = FloorPlanData.fromJson(planJson);

    expect(plan.width, 40);
    expect(plan.height, 25);
    expect(plan.tables.map((t) => t.number), ['12', 'T1']);
    expect(plan.tables[0].rect, const PlanRect(4, 2, 2, 1));
    expect(plan.tables[0].shape, PlanShape.rect);
    expect(plan.tables[0].active, isTrue);
    expect(plan.tables[1].shape, PlanShape.round);
    expect(plan.tables[1].groupId, 7);
    expect(plan.tables[1].active, isFalse);
    expect(plan.zones.single.name, 'Terrace');
    expect(plan.zones.single.rect, const PlanRect(20, 0, 10, 10));
    // Unknown kinds from a newer server are skipped.
    expect(plan.elements.single.kind, PlanElementKind.bar);
    expect(plan.elements.single.text, 'Bar');
    expect(plan.isEmpty, isFalse);
    expect(FloorPlanData.fromJson({'width': 30, 'height': 20}).isEmpty, isTrue);
  });

  test('save sends the documented body and returns the stored plan', () async {
    final requests = <http.Request>[];
    final api = FloorPlanApi(ApiClient(
      baseUrl: 'http://backend',
      tokenStore: InMemoryTokenStore()..token = 't',
      httpClient: MockClient((r) async {
        requests.add(r);
        return http.Response(jsonEncode(planJson), 200, headers: {'content-type': 'application/json'});
      }),
    ));

    final saved = await api.save(const FloorPlanData(
      width: 40,
      height: 25,
      tables: [
        PlanTable(id: 1, number: '12', rect: PlanRect(4, 2, 2, 1)),
        PlanTable(id: 2, number: 'T1', groupId: 7, rect: PlanRect(21, 1, 1, 1), shape: PlanShape.round),
      ],
      zones: [PlanZone(groupId: 7, name: 'Terrace', rect: PlanRect(20, 0, 10, 10))],
      elements: [
        PlanElement(kind: PlanElementKind.bar, rect: PlanRect(0, 24, 6, 1), text: ' Bar '),
        PlanElement(kind: PlanElementKind.wall, rect: PlanRect(0, 0, 40, 1), text: ''),
      ],
    ));

    expect(requests.single.method, 'PUT');
    expect(requests.single.url.path, '/admin/floor-plan');
    expect(jsonDecode(requests.single.body), {
      'width': 40,
      'height': 25,
      'tables': [
        {'id': 1, 'x': 4, 'y': 2, 'w': 2, 'h': 1, 'shape': 'RECT'},
        {'id': 2, 'x': 21, 'y': 1, 'w': 1, 'h': 1, 'shape': 'ROUND'},
      ],
      'zones': [
        {'groupId': 7, 'x': 20, 'y': 0, 'w': 10, 'h': 10},
      ],
      'elements': [
        {'kind': 'BAR', 'x': 0, 'y': 24, 'w': 6, 'h': 1, 'text': 'Bar'},
        {'kind': 'WALL', 'x': 0, 'y': 0, 'w': 40, 'h': 1, 'text': null},
      ],
    });
    expect(saved.tables, hasLength(2));
  });

  test('waiter and admin plans are read from their endpoints', () async {
    final paths = <String>[];
    final api = FloorPlanApi(ApiClient(
      baseUrl: 'http://backend',
      tokenStore: InMemoryTokenStore()..token = 't',
      httpClient: MockClient((r) async {
        paths.add(r.url.path);
        return http.Response(jsonEncode(planJson), 200, headers: {'content-type': 'application/json'});
      }),
    ));

    await api.waiterPlan();
    await api.adminPlan();

    expect(paths, ['/floor-plan', '/admin/floor-plan']);
  });

  group('downloadPdf', () {
    FloorPlanApi api(List<Uri> urls, Map<String, String> headers) => FloorPlanApi(ApiClient(
          baseUrl: 'http://backend',
          tokenStore: InMemoryTokenStore()..token = 't',
          httpClient: MockClient((r) async {
            urls.add(r.url);
            return http.Response.bytes([37, 80, 68, 70], 200, headers: headers);
          }),
        ));

    test('sends the paper and saves under the server\'s file name', () async {
      final saver = RecordingFileSaver.install();
      final urls = <Uri>[];

      final name = await api(urls, {'content-disposition': 'attachment; filename="Tischplan.pdf"'}).downloadPdf('A3');

      expect(urls.single.path, '/floor-plan.pdf');
      expect(urls.single.queryParameters, {'paper': 'A3'});
      expect(name, 'Tischplan.pdf');
      expect(saver.saved.single.name, 'Tischplan.pdf');
      expect(saver.saved.single.mimeType, 'application/pdf');
      expect(saver.saved.single.bytes, [37, 80, 68, 70]);
    });

    test('falls back to Floor-plan.pdf without a file name', () async {
      final saver = RecordingFileSaver.install();

      final name = await api([], {}).downloadPdf('A4');

      expect(name, 'Floor-plan.pdf');
      expect(saver.saved.single.name, 'Floor-plan.pdf');
    });
  });
}
