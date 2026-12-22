part of 'fake_backend.dart';

/// In-memory stand-in for the inventory (change add-optional-inventory):
/// stock on the items (`tracked`, `stock`, `minStock`), the journal in
/// [FakeBackend.movements], the admin endpoints, and the stock check on send.
extension FakeInventory on FakeBackend {
  /// Turns tracking on for [itemId] with [stock] and an optional minimum.
  void track(int itemId, int stock, {int? minStock}) {
    final i = items.firstWhere((i) => i['id'] == itemId);
    i
      ..['tracked'] = true
      ..['stock'] = stock
      ..['minStock'] = minStock;
    _movement(i, 'start', stock, null);
  }

  /// Pieces of [itemId] held by guest orders waiting for payment (change
  /// self-ordering).
  void reserve(int itemId, int qty) => items.firstWhere((i) => i['id'] == itemId)['reserved'] = qty;

  int? stockOf(int itemId) => items.firstWhere((i) => i['id'] == itemId)['stock'] as int?;

  bool get _inventoryOn => salon.has('inventory');

  static bool _tracked(Map<String, dynamic> i) => i['tracked'] == true;

  static bool _low(Map<String, dynamic> i) =>
      _tracked(i) && i['minStock'] != null && (i['stock'] as int) <= (i['minStock'] as int);

  bool _soldOut(Map<String, dynamic> i) => _inventoryOn && _tracked(i) && i['stock'] == 0;

  Map<String, dynamic> _stockJson(Map<String, dynamic> i) => {
    'id': i['id'],
    'name': i['name'],
    'tracked': _tracked(i),
    'stock': _tracked(i) ? i['stock'] : null,
    'minStock': _tracked(i) ? i['minStock'] : null,
    'low': _low(i),
    'reserved': _tracked(i) ? (i['reserved'] as int? ?? 0) : 0,
  };

  void _movement(Map<String, dynamic> i, String kind, int delta, String? note, {int? orderId}) {
    movements.add({
      'id': movements.length + 1,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'menuItemId': i['id'],
      'itemName': i['name'],
      'kind': kind,
      'delta': delta,
      'stockAfter': i['stock'],
      'staffName': 'Boss',
      'note': note,
      'orderId': orderId,
    });
  }

  /// The 409 of POST /orders when tracked items are short, or null.
  http.Response? _checkStock(List<Map<String, dynamic>> lines) {
    if (!_inventoryOn) return null;
    final qty = <int, int>{};
    for (final l in lines) {
      qty.update(l['menuItemId'] as int, (q) => q + (l['qty'] as int), ifAbsent: () => l['qty'] as int);
    }
    final short = [
      for (final MapEntry(key: id, value: q) in qty.entries)
        if (items.firstWhere((i) => i['id'] == id) case final i when _tracked(i) && (i['stock'] as int) < q)
          {'menuItemId': id, 'name': i['name'], 'available': i['stock']},
    ];
    if (short.isEmpty) return null;
    return FakeBackend._json(409, {
      'status': 409,
      'detail': 'Not enough in stock: ${short.map((s) => '${s['name']} (${s['available']} left)').join(', ')}',
      'insufficientStock': short,
    });
  }

  /// Reduces the stock of the tracked items of a sent order.
  void _recordSale(List<Map<String, dynamic>> lines, int orderId) {
    if (!_inventoryOn) return;
    final qty = <int, int>{};
    for (final l in lines) {
      qty.update(l['menuItemId'] as int, (q) => q + (l['qty'] as int), ifAbsent: () => l['qty'] as int);
    }
    for (final MapEntry(key: id, value: q) in qty.entries) {
      final i = items.firstWhere((i) => i['id'] == id);
      if (!_tracked(i)) continue;
      i['stock'] = (i['stock'] as int) - q;
      _movement(i, 'sale', -q, null, orderId: orderId);
    }
  }

  http.Response? _inventoryRoutes(http.Request r, Map<String, dynamic>? body) {
    final path = r.url.path;
    if (!path.startsWith('/admin/inventory')) return null;
    if (!_inventoryOn) {
      return FakeBackend._json(409, {
        'status': 409,
        'detail': 'Inventory is switched off',
        'code': 'feature_disabled',
        'feature': 'inventory',
      });
    }
    if (path == '/admin/inventory/items') {
      return FakeBackend._json(200, {
        'categories': [
          for (final c in categories)
            if (items.any((i) => i['categoryId'] == c['id']))
              {
                'id': c['id'],
                'name': c['name'],
                'items': [
                  for (final i in items)
                    if (i['categoryId'] == c['id']) _stockJson(i),
                ],
              },
        ],
        'lowCount': items.where(_low).length,
      });
    }
    if (path == '/admin/inventory/movements') {
      final itemId = int.tryParse(r.url.queryParameters['itemId'] ?? '');
      return FakeBackend._json(200, {
        'from': r.url.queryParameters['from'],
        'to': r.url.queryParameters['to'],
        'movements': [
          for (final m in movements.reversed)
            if (itemId == null || m['menuItemId'] == itemId) m,
        ],
      });
    }
    if (path == '/admin/inventory/export.xlsx') {
      final q = r.url.queryParameters;
      return http.Response.bytes(
        [80, 75, 3, 4],
        200,
        headers: {
          'content-type': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          'content-disposition': 'attachment; filename="Inventory_${q['from']}_${q['to']}.xlsx"',
        },
      );
    }
    final m = RegExp(r'^/admin/inventory/items/(\d+)/(tracking|receipts|counts)$').firstMatch(path);
    if (m == null) return null;
    final i = items.firstWhere((i) => i['id'] == int.parse(m.group(1)!));
    switch (m.group(2)) {
      case 'tracking':
        if (body!['tracked'] != true) {
          i['tracked'] = false;
        } else if (_tracked(i)) {
          i['minStock'] = body['minStock'];
        } else {
          final stock = body['stock'] as int?;
          if (stock == null) {
            return FakeBackend._problem(400, 'Validation failed', {'stock': 'Enter the starting stock'});
          }
          i
            ..['tracked'] = true
            ..['stock'] = stock
            ..['minStock'] = body['minStock'];
          _movement(i, 'start', stock, null);
        }
        return FakeBackend._json(200, _stockJson(i));
      case 'receipts':
        final qty = body!['qty'] as int;
        i['stock'] = (i['stock'] as int) + qty;
        _movement(i, 'receipt', qty, body['note'] as String?);
        return FakeBackend._json(201, _stockJson(i));
      default:
        final reason = (body!['reason'] as String?)?.trim() ?? '';
        if (reason.isEmpty) {
          return FakeBackend._problem(400, 'Validation failed', {'reason': 'Required'});
        }
        final stock = body['stock'] as int;
        final delta = stock - (i['stock'] as int);
        i['stock'] = stock;
        _movement(i, 'count', delta, reason);
        return FakeBackend._json(201, _stockJson(i));
    }
  }
}
