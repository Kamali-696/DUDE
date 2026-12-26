import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/settings_table.dart';

part 'settings_dao.g.dart';

/// Data Access Object for key-value user [Settings].
@DriftAccessor(tables: [Settings])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  Future<String?> getValue(String key) async {
    final row = await (select(settings)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<List<Setting>> getAllSettings() {
    return (select(settings)..orderBy([(t) => OrderingTerm.asc(t.key)])).get();
  }

  /// Inserts a new setting or updates its stored value if [key] already exists.
  Future<void> setValue(String key, String value) {
    return into(settings).insertOnConflictUpdate(
      SettingsCompanion.insert(key: key, value: value),
    );
  }

  Future<int> deleteValue(String key) {
    return (delete(settings)..where((t) => t.key.equals(key))).go();
  }
}
