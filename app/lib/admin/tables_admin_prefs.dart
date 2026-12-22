import 'package:shared_preferences/shared_preferences.dart';

/// The collapsed sections of the admin table list for one user, stored on
/// this device (change collapsible-table-groups, design D1). Entries are group
/// ids as strings and `none` for "No group". Storing the collapsed sections,
/// not the expanded ones, lets new groups start expanded.
class TablesAdminPrefs {
  TablesAdminPrefs(this.userId);

  final int userId;

  String get _key => 'adminTables.collapsed.$userId';

  /// The stored collapsed section keys, empty without any.
  Future<Set<String>> loadCollapsed() async =>
      {...?(await SharedPreferences.getInstance()).getStringList(_key)};

  Future<void> saveCollapsed(Set<String> keys) async =>
      (await SharedPreferences.getInstance()).setStringList(_key, keys.toList());
}
