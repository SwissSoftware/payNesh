import 'dart:convert';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:paynesh_pos/api/api_client.dart';
import 'package:paynesh_pos/auth/token_store.dart';
import 'package:paynesh_pos/l10n/app_localizations.dart';

void main() {
  group('Accept header (change fix-file-download-accept-header)', () {
    late Map<String, String?> accepts;

    ApiClient client() => ApiClient(
      baseUrl: 'http://pos',
      tokenStore: InMemoryTokenStore(),
      httpClient: MockClient((r) async {
        accepts[r.url.path] = r.headers['Accept'];
        if (r.url.path.endsWith('.pdf')) {
          return http.Response.bytes(
            [1, 2, 3],
            200,
            headers: {
              'content-type': 'application/pdf',
              'content-disposition': 'attachment; filename="Rechnung-2026-0042.pdf"',
            },
          );
        }
        return http.Response('{"ok":true}', 200, headers: {'content-type': 'application/json'});
      }),
    );

    setUp(() => accepts = {});

    test('getBytes sends */* so file endpoints do not answer 406', () async {
      final file = await client().getBytes('/invoices/1/pdf.pdf');

      expect(accepts['/invoices/1/pdf.pdf'], '*/*');
      expect(file.bytes, [1, 2, 3]);
      expect(file.filename, 'Rechnung-2026-0042.pdf');
    });

    test('JSON calls still send application/json', () async {
      await client().get('/settings');

      expect(accepts['/settings'], 'application/json');
    });
  });

  test('getBytes turns a problem+json error into an ApiError with its detail', () async {
    final api = ApiClient(
      baseUrl: 'http://pos',
      tokenStore: InMemoryTokenStore(),
      httpClient: MockClient(
        (r) async => http.Response(
          jsonEncode({
            'type': 'about:blank',
            'title': 'Not Found',
            'status': 404,
            'detail': 'Invoice 99 not found',
          }),
          404,
          headers: {'content-type': 'application/problem+json'},
        ),
      ),
    );

    await expectLater(
      api.getBytes('/invoices/99/pdf'),
      throwsA(
        isA<ApiError>()
            .having((e) => e.status, 'status', 404)
            .having((e) => e.message, 'message', 'Invoice 99 not found'),
      ),
    );
  });

  group('own messages follow the app language (change add-multilanguage-support)', () {
    ApiClient client(http.Response Function() answer, {bool offline = false}) => ApiClient(
      baseUrl: 'http://pos',
      tokenStore: InMemoryTokenStore(),
      httpClient: MockClient((r) async => offline ? throw http.ClientException('down') : answer()),
    );

    test('English by default', () async {
      final api = client(() => http.Response('', 200), offline: true);
      await expectLater(api.get('/x'), throwsA(isA<ApiError>().having((e) => e.message, 'message', 'No connection to the server')));
    });

    test('German when the app is German; server messages stay as sent', () async {
      final de = lookupAppLocalizations(const Locale('de'));
      final offline = client(() => http.Response('', 200), offline: true)..texts = () => de;
      await expectLater(offline.get('/x'), throwsA(isA<ApiError>().having((e) => e.message, 'message', 'Keine Verbindung zum Server')));

      final noProblem = client(() => http.Response('oops', 500))..texts = () => de;
      await expectLater(noProblem.get('/x'), throwsA(isA<ApiError>().having((e) => e.message, 'message', 'Fehler 500')));

      final problem = client(() => http.Response(jsonEncode({'detail': 'Tisch nicht gefunden'}), 404))..texts = () => de;
      await expectLater(problem.get('/x'), throwsA(isA<ApiError>().having((e) => e.message, 'message', 'Tisch nicht gefunden')));
    });
  });
}
