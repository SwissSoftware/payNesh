import '../api/api_client.dart';
import '../export/file_saver.dart';
import '../invoices/invoice_api.dart' show isoDate;

/// The stock of one menu item (spec inventory). [stock] and [minStock] are
/// null while the item is not tracked.
class StockItem {
  const StockItem({
    required this.id,
    required this.name,
    required this.tracked,
    this.stock,
    this.minStock,
    this.low = false,
    this.reserved = 0,
  });

  factory StockItem.fromJson(Map<String, dynamic> json) => StockItem(
    id: json['id'] as int,
    name: json['name'] as String,
    tracked: json['tracked'] as bool? ?? false,
    stock: json['stock'] as int?,
    minStock: json['minStock'] as int?,
    low: json['low'] as bool? ?? false,
    reserved: json['reserved'] as int? ?? 0,
  );

  final int id;
  final String name;
  final bool tracked;
  final int? stock;
  final int? minStock;

  /// At or below the minimum stock (spec inventory, "Minimum stock warning").
  final bool low;

  /// Pieces held by guest orders waiting for payment (spec inventory,
  /// "Counting below the reserved quantity").
  final int reserved;
}

class StockCategory {
  const StockCategory({required this.id, required this.name, required this.items});

  factory StockCategory.fromJson(Map<String, dynamic> json) => StockCategory(
    id: json['id'] as int,
    name: json['name'] as String,
    items: [
      for (final i in json['items'] as List) StockItem.fromJson(i as Map<String, dynamic>),
    ],
  );

  final int id;
  final String name;
  final List<StockItem> items;
}

/// GET /admin/inventory/items.
class InventoryList {
  const InventoryList({required this.categories, required this.lowCount});

  factory InventoryList.fromJson(Map<String, dynamic> json) => InventoryList(
    categories: [
      for (final c in json['categories'] as List)
        StockCategory.fromJson(c as Map<String, dynamic>),
    ],
    lowCount: json['lowCount'] as int? ?? 0,
  );

  final List<StockCategory> categories;
  final int lowCount;
}

/// The kinds of journal entries.
enum MovementKind { start, receipt, count, sale, cancel }

/// A journal entry (spec inventory, "Movement journal").
class StockMovement {
  const StockMovement({
    required this.id,
    required this.createdAt,
    required this.itemName,
    required this.kind,
    required this.delta,
    required this.stockAfter,
    required this.staffName,
    this.menuItemId,
    this.note,
    this.orderId,
  });

  factory StockMovement.fromJson(Map<String, dynamic> json) => StockMovement(
    id: json['id'] as int,
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    menuItemId: json['menuItemId'] as int?,
    itemName: json['itemName'] as String,
    kind: MovementKind.values.byName(json['kind'] as String),
    delta: json['delta'] as int,
    stockAfter: json['stockAfter'] as int,
    staffName: json['staffName'] as String? ?? '',
    note: json['note'] as String?,
    orderId: json['orderId'] as int?,
  );

  final int id;
  final DateTime createdAt;
  final int? menuItemId;
  final String itemName;
  final MovementKind kind;
  final int delta;
  final int stockAfter;
  final String staffName;
  final String? note;
  final int? orderId;
}

/// The admin inventory endpoints (change add-optional-inventory, design D5).
class InventoryApi {
  InventoryApi(this.api);

  final ApiClient api;

  Future<InventoryList> items() async =>
      InventoryList.fromJson(await api.get('/admin/inventory/items') as Map<String, dynamic>);

  /// Turns tracking on with a starting [stock], or changes [minStock] of a
  /// tracked item.
  Future<StockItem> track(int itemId, {int? stock, int? minStock}) async => StockItem.fromJson(
    await api.put('/admin/inventory/items/$itemId/tracking', {
      'tracked': true,
      'stock': ?stock,
      'minStock': minStock,
    }) as Map<String, dynamic>,
  );

  Future<StockItem> untrack(int itemId) async => StockItem.fromJson(
    await api.put('/admin/inventory/items/$itemId/tracking', {'tracked': false})
        as Map<String, dynamic>,
  );

  Future<StockItem> receipt(int itemId, int qty, {String? note}) async => StockItem.fromJson(
    await api.post('/admin/inventory/items/$itemId/receipts', {
      'qty': qty,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    }) as Map<String, dynamic>,
  );

  Future<StockItem> count(int itemId, int stock, String reason) async => StockItem.fromJson(
    await api.post('/admin/inventory/items/$itemId/counts', {
      'stock': stock,
      'reason': reason.trim(),
    }) as Map<String, dynamic>,
  );

  /// Journal entries of the period, newest first; of one item if [itemId] is
  /// given.
  Future<List<StockMovement>> movements(DateTime from, DateTime to, {int? itemId}) async {
    final json =
        await api.get(
              '/admin/inventory/movements?from=${isoDate(from)}&to=${isoDate(to)}'
              '${itemId == null ? '' : '&itemId=$itemId'}',
            )
            as Map<String, dynamic>;
    return [
      for (final m in json['movements'] as List)
        StockMovement.fromJson(m as Map<String, dynamic>),
    ];
  }

  /// Downloads the stock list and the journal of the period as Excel and
  /// saves it. Returns the file name.
  Future<String> downloadExcel(DateTime from, DateTime to) async {
    final file = await api.getBytes(
      '/admin/inventory/export.xlsx?from=${isoDate(from)}&to=${isoDate(to)}',
    );
    final name = file.filename ?? 'Inventory_${isoDate(from)}_${isoDate(to)}.xlsx';
    await FileSaver.instance.save(
      name,
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      file.bytes,
    );
    return name;
  }
}
