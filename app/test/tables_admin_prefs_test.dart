import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/admin/tables_admin_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Change collapsible-table-groups, task 1.1.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('without stored sections none are collapsed', () async {
    expect(await TablesAdminPrefs(1).loadCollapsed(), isEmpty);
  });

  test('collapsed sections of two users are stored separately', () async {
    await TablesAdminPrefs(1).saveCollapsed({'10', 'none'});
    await TablesAdminPrefs(2).saveCollapsed({'20'});

    expect(await TablesAdminPrefs(1).loadCollapsed(), {'10', 'none'});
    expect(await TablesAdminPrefs(2).loadCollapsed(), {'20'});
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('adminTables.collapsed.1'), unorderedEquals(['10', 'none']));
    expect(prefs.getStringList('adminTables.collapsed.2'), ['20']);
  });

  test('an empty set round-trips', () async {
    await TablesAdminPrefs(1).saveCollapsed({'10'});
    await TablesAdminPrefs(1).saveCollapsed({});

    expect(await TablesAdminPrefs(1).loadCollapsed(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('adminTables.collapsed.1'), isEmpty);
  });
}
