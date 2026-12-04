import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [Settings])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.attachedDatabase);

  Stream<Map<String, String>> watchAll() =>
      select(settings)
          .watch()
          .map((rows) => {for (final r in rows) r.key: r.value});

  Future<Map<String, String>> getAll() async => {
    for (final r in await select(settings).get()) r.key: r.value,
  };

  Future<String?> getValue(String key) async => (await (select(
    settings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setValue(String key, String value) => into(settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  /// Writes several values in one transaction.
  Future<void> setAll(Map<String, String> values) => batch((b) {
    b.insertAllOnConflictUpdate(settings, [
      for (final e in values.entries)
        SettingsCompanion.insert(key: e.key, value: e.value),
    ]);
  });
}
