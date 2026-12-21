import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The cart saved while the guest is on the payment page, so it is still there
/// when the payment was cancelled or failed (spec self-ordering, "Confirmation
/// page"). Only on the guest's own device; the monitor never saves it.
class SavedCart {
  SavedCart({required this.token, required this.guestName, required this.lines});

  factory SavedCart.fromJson(Map<String, dynamic> json) => SavedCart(
        token: json['token'] as String,
        guestName: json['guestName'] as String? ?? '',
        lines: [
          for (final l in json['lines'] as List)
            (itemId: l['itemId'] as int, qty: l['qty'] as int, note: l['note'] as String?),
        ],
      );

  final String token;
  final String guestName;
  final List<({int itemId, int qty, String? note})> lines;

  Map<String, dynamic> toJson() => {
        'token': token,
        'guestName': guestName,
        'lines': [
          for (final l in lines) {'itemId': l.itemId, 'qty': l.qty, 'note': l.note},
        ],
      };
}

abstract class GuestCartStore {
  Future<SavedCart?> read();

  Future<void> write(SavedCart cart);

  Future<void> clear();
}

class SharedPreferencesCartStore implements GuestCartStore {
  static const _key = 'guest.cart';

  @override
  Future<SavedCart?> read() async {
    final text = (await SharedPreferences.getInstance()).getString(_key);
    if (text == null) return null;
    try {
      return SavedCart.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(SavedCart cart) async =>
      (await SharedPreferences.getInstance()).setString(_key, jsonEncode(cart.toJson()));

  @override
  Future<void> clear() async => (await SharedPreferences.getInstance()).remove(_key);
}

class InMemoryCartStore implements GuestCartStore {
  SavedCart? cart;

  @override
  Future<SavedCart?> read() async => cart;

  @override
  Future<void> write(SavedCart cart) async => this.cart = cart;

  @override
  Future<void> clear() async => cart = null;
}
