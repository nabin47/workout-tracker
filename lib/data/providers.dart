import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/exercise/exercise.dart';
import '../domain/settings/app_settings.dart';
import 'database/app_database.dart';
import 'repositories/exercise_repository.dart';
import 'repositories/settings_repository.dart';
import 'seed/exercise_seed.dart';

/// The single database instance. Tests override this with an in-memory one.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

/// Loads the seed JSON. Overridable in tests.
final exerciseSeedLoaderProvider = Provider<Future<String> Function()>(
  (ref) =>
      () => rootBundle.loadString(exerciseSeedAsset),
);

/// One-time work before the app shows its tabs: seed the exercise library.
final appStartupProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(databaseProvider);
  await ensureExercisesSeeded(db, ref.watch(exerciseSeedLoaderProvider));
});

final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) => ExerciseRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final settingsProvider = StreamProvider<AppSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// Every exercise, archived included; screens filter with the domain search.
final exercisesProvider = StreamProvider<List<Exercise>>(
  (ref) => ref.watch(exerciseRepositoryProvider).watchAll(),
);

final exerciseByIdProvider = StreamProvider.family<Exercise?, String>(
  (ref, id) => ref.watch(exerciseRepositoryProvider).watchById(id),
);

final recentExerciseIdsProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(exerciseRepositoryProvider).watchRecentlyUsedIds(),
);
