import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/data/database/app_database.dart';
import 'package:liftlog/data/repositories/settings_repository.dart';
import 'package:liftlog/domain/settings/app_settings.dart';
import 'package:liftlog/domain/units.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = newTestDatabase();
    repo = SettingsRepository(db);
  });
  tearDown(() => db.close());

  test('empty database gives defaults', () async {
    expect(await repo.get(), const AppSettings());
  });

  test('save then read back', () async {
    final s = const AppSettings()
        .withUnit(WeightUnit.lb)
        .copyWith(themeMode: AppThemeMode.dark, defaultRestSeconds: 75);
    await repo.save(s);
    expect(await repo.get(), s);
  });

  test('watch emits on change', () async {
    final values = <WeightUnit>[];
    final sub = repo.watch().listen((s) => values.add(s.unit));
    await pumpEventQueue();
    await repo.save(const AppSettings().withUnit(WeightUnit.lb));
    await pumpEventQueue();
    await sub.cancel();
    expect(values, [WeightUnit.kg, WeightUnit.lb]);
  });
}
