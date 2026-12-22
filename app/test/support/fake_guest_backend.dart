import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:paynesh_pos/guest/guest_api.dart';

/// The public guest endpoints in memory (change self-ordering, task 7.x).
/// Server messages depend on `Accept-Language`, like the real backend.
class FakeGuestBackend {
  String state = 'ok';
  String businessName = 'Sonne';
  String language = 'de';
  String currency = 'CHF';
  bool tables = true;
  String? tableNumber = '12';
  String? tableName = 'Terrace window';

  final categories = <Map<String, dynamic>>[];
  final soldOut = <int>{};

  /// Each submit's body and Accept-Language.
  final submits = <({Map<String, dynamic> body, String? language, String? key})>[];

  /// Accept-Language of every request.
  final languages = <String?>[];

  /// Order states by guest key.
  final orders = <String, Map<String, dynamic>>{};

  int orderPolls = 0;
  int _nextOrder = 41;

  /// When set, the next submit answers 409 with an insufficient-stock message.
  bool nextSubmitSoldOut = false;

  int addItem(String category, String name, int priceRappen) {
    var c = categories.where((c) => c['name'] == category).firstOrNull;
    if (c == null) {
      c = {'id': categories.length + 1, 'name': category, 'items': <Map<String, dynamic>>[]};
      categories.add(c);
    }
    final id = 100 + categories.fold<int>(0, (n, c) => n + (c['items'] as List).length);
    (c['items'] as List).add({
      'id': id,
      'name': name,
      'description': null,
      'price': formatRappen(priceRappen),
      'priceRappen': priceRappen,
      'imageUrl': null,
    });
    return id;
  }

  /// The provider captured the payment of [guestKey]'s order.
  void capture(String guestKey) {
    final o = orders[guestKey]!;
    o['status'] = 'sent';
    o['time'] = '2026-12-20T18:31:00Z';
    o['paymentUrl'] = null;
  }

  void expire(String guestKey) => orders[guestKey]!['status'] = 'expired';

  String get lastKey => orders.keys.last;

  GuestApi api() => GuestApi(baseUrl: 'http://guest', httpClient: MockClient(_handle));

  static const _notAvailable = {
    'en': 'Self-ordering is currently not available, please order with the staff',
    'de': 'Selbstbestellung ist momentan nicht verfügbar, bitte bei unserem Personal bestellen',
    'it': 'L\'ordinazione autonoma non è disponibile al momento, si prega di ordinare presso il personale',
  };

  static const _soldOut = {
    'en': 'Not enough stock: {0}',
    'de': 'Nicht genug an Lager: {0}',
    'it': 'Scorte insufficienti: {0}',
    'fr': 'Stock insuffisant : {0}',
  };

  Future<http.Response> _handle(http.Request r) async {
    final lang = r.headers['Accept-Language'];
    languages.add(lang);
    final path = r.url.path;
    if (path.startsWith('/guest/entry/')) {
      return _json(200, {
        'businessName': businessName,
        'logoUrl': null,
        'language': language,
        'currency': currency,
        'tables': tables,
        'state': state,
        'table': state == 'ok' && tableNumber != null ? {'number': tableNumber, 'name': tableName} : null,
        'counter': state == 'ok' && tableNumber == null,
      });
    }
    if (path == '/guest/menu') {
      if (state != 'ok') return _problem(409, _notAvailable[lang] ?? _notAvailable['en']!, {'state': state});
      return _json(200, {
        'categories': [
          for (final c in categories)
            {
              'id': c['id'],
              'name': c['name'],
              'items': [
                for (final i in c['items'] as List) {...i as Map<String, dynamic>, 'soldOut': soldOut.contains(i['id'])},
              ],
            },
        ],
      });
    }
    if (path == '/guest/orders' && r.method == 'POST') {
      final body = jsonDecode(r.body) as Map<String, dynamic>;
      submits.add((body: body, language: lang, key: r.headers['Idempotency-Key']));
      if (nextSubmitSoldOut) {
        nextSubmitSoldOut = false;
        final first = (body['lines'] as List).first as Map<String, dynamic>;
        final name = _itemName(first['menuItemId'] as int);
        return _problem(409, (_soldOut[lang] ?? _soldOut['en']!).replaceAll('{0}', name), {
          'insufficientStock': [
            {'menuItemId': first['menuItemId'], 'name': name, 'available': 0},
          ],
        });
      }
      final key = 'gk${orders.length + 1}';
      final lines = [
        for (final l in body['lines'] as List)
          {
            'name': _itemName(l['menuItemId'] as int),
            'qty': l['qty'],
            'note': l['note'],
            'total': formatRappen((l['qty'] as int) * _itemPrice(l['menuItemId'] as int)),
          },
      ];
      final total = (body['lines'] as List)
          .fold<int>(0, (n, l) => n + (l['qty'] as int) * _itemPrice(l['menuItemId'] as int));
      orders[key] = {
        'orderNumber': _nextOrder++,
        'status': 'pending_payment',
        'guestName': body['guestName'],
        'time': '2026-12-20T18:30:00Z',
        'tableNumber': tableNumber,
        'counter': tableNumber == null,
        'lines': lines,
        'total': formatRappen(total),
        'currency': currency,
        'paymentUrl': 'https://pay.example/?payment=$key',
      };
      return _json(201, {'guestKey': key, 'paymentUrl': 'https://pay.example/?payment=$key'});
    }
    final order = RegExp(r'^/guest/orders/(.+)$').firstMatch(path);
    if (order != null && r.method == 'GET') {
      orderPolls++;
      final o = orders[order.group(1)];
      if (o == null) return _problem(404, 'Order not found');
      return _json(200, o);
    }
    return _problem(404, 'Not found: $path');
  }

  Map<String, dynamic> _item(int id) => [
        for (final c in categories) ...(c['items'] as List).cast<Map<String, dynamic>>(),
      ].firstWhere((i) => i['id'] == id);

  String _itemName(int id) => _item(id)['name'] as String;

  int _itemPrice(int id) => _item(id)['priceRappen'] as int;

  static http.Response _json(int status, Object body) => http.Response(jsonEncode(body), status,
      headers: {'content-type': 'application/json; charset=utf-8'});

  static http.Response _problem(int status, String detail, [Map<String, dynamic> extra = const {}]) =>
      http.Response(jsonEncode({'status': status, 'detail': detail, ...extra}), status,
          headers: {'content-type': 'application/problem+json; charset=utf-8'});
}
