import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/inventory/inventory_api.dart';

/// Parsing of the inventory API (change add-optional-inventory, task 5.1).
void main() {
  test('parses items with tracking, stock, minimum, and the low mark', () {
    final list = InventoryList.fromJson({
      'categories': [
        {
          'id': 1,
          'name': 'Drinks',
          'items': [
            {'id': 10, 'name': 'Cola', 'tracked': true, 'stock': 6, 'minStock': 6, 'low': true},
            {'id': 11, 'name': 'Fanta', 'tracked': false, 'stock': null, 'minStock': null, 'low': false},
          ],
        },
      ],
      'lowCount': 1,
    });

    expect(list.lowCount, 1);
    final [cola, fanta] = list.categories.single.items;
    expect((cola.id, cola.name, cola.tracked, cola.stock, cola.minStock, cola.low),
        (10, 'Cola', true, 6, 6, true));
    expect((fanta.tracked, fanta.stock, fanta.minStock, fanta.low), (false, null, null, false));
  });

  test('parses journal entries', () {
    final sale = StockMovement.fromJson({
      'id': 3,
      'createdAt': '2026-12-05T09:15:00Z',
      'menuItemId': 10,
      'itemName': 'Cola',
      'kind': 'sale',
      'delta': -4,
      'stockAfter': 6,
      'staffName': 'Anna',
      'note': null,
      'orderId': 42,
      'orderLineId': null,
    });
    expect(sale.kind, MovementKind.sale);
    expect((sale.delta, sale.stockAfter, sale.orderId, sale.note), (-4, 6, 42, null));
    expect(sale.createdAt, DateTime.utc(2026, 12, 5, 9, 15).toLocal());

    final deleted = StockMovement.fromJson({
      'id': 4,
      'createdAt': '2026-12-06T10:00:00Z',
      'menuItemId': null,
      'itemName': 'Fanta',
      'kind': 'receipt',
      'delta': 6,
      'stockAfter': 8,
      'staffName': 'Boss',
      'note': 'Delivery',
    });
    expect((deleted.menuItemId, deleted.kind, deleted.note), (null, MovementKind.receipt, 'Delivery'));
  });
}
