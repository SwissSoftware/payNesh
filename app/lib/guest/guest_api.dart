import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

/// An error answer of the guest endpoints, with the server's message in the
/// guest's language (spec localization, "Messages to guests in the guest's
/// language").
class GuestApiError implements Exception {
  GuestApiError(this.status, this.message, [this.details = const {}]);

  final int status;
  final String message;

  /// Extra members of the problem answer, e.g. `state` or `insufficientStock`.
  final Map<String, dynamic> details;

  bool get isConnectionError => status == 0;

  @override
  String toString() => message;
}

/// What a QR code allows (`GET /guest/entry/{token}`).
class GuestEntry {
  GuestEntry({
    required this.businessName,
    required this.logoUrl,
    required this.language,
    required this.currency,
    required this.tables,
    required this.state,
    required this.tableNumber,
    required this.tableName,
    required this.counter,
  });

  factory GuestEntry.fromJson(Map<String, dynamic> json) {
    final table = json['table'] as Map<String, dynamic>?;
    return GuestEntry(
      businessName: json['businessName'] as String? ?? '',
      logoUrl: json['logoUrl'] as String?,
      language: json['language'] as String? ?? 'en',
      currency: json['currency'] as String? ?? 'CHF',
      tables: json['tables'] as bool? ?? false,
      state: json['state'] as String? ?? 'invalid_code',
      tableNumber: table?['number'] as String?,
      tableName: table?['name'] as String?,
      counter: json['counter'] as bool? ?? false,
    );
  }

  final String businessName;
  final String? logoUrl;
  final String language;
  final String currency;
  final bool tables;

  /// ok, not_available, invalid_code, scan_table_code, or order_with_staff.
  final String state;
  final String? tableNumber;
  final String? tableName;
  final bool counter;

  bool get ok => state == 'ok';
}

class GuestItem {
  GuestItem({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.priceRappen,
    this.imageUrl,
    this.soldOut = false,
  });

  factory GuestItem.fromJson(Map<String, dynamic> json) => GuestItem(
        id: json['id'] as int,
        name: json['name'] as String,
        description: json['description'] as String?,
        price: json['price'] as String,
        priceRappen: json['priceRappen'] as int,
        imageUrl: json['imageUrl'] as String?,
        soldOut: json['soldOut'] as bool? ?? false,
      );

  final int id;
  final String name;
  final String? description;
  final String price;
  final int priceRappen;
  final String? imageUrl;
  final bool soldOut;
}

class GuestCategory {
  GuestCategory(this.id, this.name, this.items);

  factory GuestCategory.fromJson(Map<String, dynamic> json) => GuestCategory(
        json['id'] as int,
        json['name'] as String,
        [for (final i in json['items'] as List) GuestItem.fromJson(i as Map<String, dynamic>)],
      );

  final int id;
  final String name;
  final List<GuestItem> items;
}

class GuestOrderLine {
  GuestOrderLine(this.name, this.qty, this.note, this.total);

  final String name;
  final int qty;
  final String? note;
  final String total;
}

/// The guest's order (`GET /guest/orders/{guestKey}`).
class GuestOrder {
  GuestOrder({
    required this.orderNumber,
    required this.status,
    this.guestName,
    required this.time,
    this.tableNumber,
    required this.counter,
    required this.lines,
    required this.total,
    required this.currency,
    this.paymentUrl,
  });

  factory GuestOrder.fromJson(Map<String, dynamic> json) => GuestOrder(
        orderNumber: json['orderNumber'] as int,
        status: json['status'] as String,
        guestName: json['guestName'] as String?,
        time: DateTime.parse(json['time'] as String),
        tableNumber: json['tableNumber'] as String?,
        counter: json['counter'] as bool? ?? false,
        lines: [
          for (final l in json['lines'] as List)
            GuestOrderLine(l['name'] as String, l['qty'] as int, l['note'] as String?, l['total'] as String),
        ],
        total: json['total'] as String,
        currency: json['currency'] as String,
        paymentUrl: json['paymentUrl'] as String?,
      );

  final int orderNumber;

  /// pending_payment, sent, expired, or voided.
  final String status;
  final String? guestName;
  final DateTime time;
  final String? tableNumber;
  final bool counter;
  final List<GuestOrderLine> lines;
  final String total;
  final String currency;
  final String? paymentUrl;

  bool get paid => status == 'sent' || status == 'voided';
}

/// One line of the cart as sent to the server.
class GuestCartLine {
  GuestCartLine(this.item, {this.qty = 1, this.note});

  final GuestItem item;
  int qty;
  String? note;

  int get totalRappen => qty * item.priceRappen;
}

/// Client of the public guest endpoints. It sends no token and keeps no
/// session (change self-ordering, design D7, D9).
class GuestApi {
  GuestApi({required this.baseUrl, http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _http;

  /// The language of the guest page; sent as `Accept-Language` so server
  /// messages come in it.
  String language = 'en';

  /// Used when the server cannot be reached.
  String connectionErrorMessage = 'No connection';

  String resolve(String url) => url.startsWith('http') ? url : '$baseUrl$url';

  Future<GuestEntry> entry(String token) async =>
      GuestEntry.fromJson(await _send('GET', '/guest/entry/${Uri.encodeComponent(token)}') as Map<String, dynamic>);

  Future<List<GuestCategory>> menu(String token) async {
    final json = await _send('GET', '/guest/menu?entry=${Uri.encodeQueryComponent(token)}') as Map<String, dynamic>;
    return [for (final c in json['categories'] as List) GuestCategory.fromJson(c as Map<String, dynamic>)];
  }

  /// Saves the cart as an order waiting for payment; returns the guest key
  /// and the payment page. [key] makes a repeated submit answer the same order.
  Future<({String guestKey, String paymentUrl})> submit({
    required String token,
    required String guestName,
    required List<GuestCartLine> lines,
    required String key,
  }) async {
    final json = await _send('POST', '/guest/orders', {
      'entry': token,
      'guestName': guestName,
      'lines': [
        for (final l in lines) {'menuItemId': l.item.id, 'qty': l.qty, 'note': l.note},
      ],
    }, key) as Map<String, dynamic>;
    return (guestKey: json['guestKey'] as String, paymentUrl: json['paymentUrl'] as String);
  }

  Future<GuestOrder> order(String guestKey) async =>
      GuestOrder.fromJson(await _send('GET', '/guest/orders/${Uri.encodeComponent(guestKey)}') as Map<String, dynamic>);

  Future<dynamic> _send(String method, String path, [Object? body, String? idempotencyKey]) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'))
      ..headers['Accept'] = 'application/json'
      ..headers['Accept-Language'] = language;
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    if (idempotencyKey != null) request.headers['Idempotency-Key'] = idempotencyKey;
    final http.Response response;
    try {
      response = await http.Response.fromStream(await _http.send(request));
    } catch (_) {
      throw GuestApiError(0, connectionErrorMessage);
    }
    final text = utf8.decode(response.bodyBytes);
    final json = text.isEmpty ? null : _tryDecode(text);
    if (response.statusCode >= 200 && response.statusCode < 300) return json;
    final problem = json is Map<String, dynamic> ? json : const <String, dynamic>{};
    throw GuestApiError(
      response.statusCode,
      problem['detail'] as String? ?? connectionErrorMessage,
      {...problem}..removeWhere((k, _) => const {'type', 'title', 'status', 'detail', 'instance'}.contains(k)),
    );
  }

  static Object? _tryDecode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}

/// A random key per submit, for `Idempotency-Key`.
String newGuestKey() {
  final random = Random.secure();
  return List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

/// "12.50" from 1250.
String formatRappen(int rappen) {
  final sign = rappen < 0 ? '-' : '';
  final abs = rappen.abs();
  return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
}
