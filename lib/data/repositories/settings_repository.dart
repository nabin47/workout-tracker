import '../../domain/settings/app_settings.dart';
import '../database/app_database.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Stream<AppSettings> watch() =>
      _db.settingsDao.watchAll().map(AppSettings.fromMap).distinct();

  Future<AppSettings> get() async =>
      AppSettings.fromMap(await _db.settingsDao.getAll());

  Future<void> save(AppSettings settings) =>
      _db.settingsDao.setAll(settings.toMap());
}
