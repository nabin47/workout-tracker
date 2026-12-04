import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/rest_alerts.dart';
import '../domain/exercise/exercise.dart';
import '../domain/settings/app_settings.dart';
import '../domain/workout/workout.dart';
import 'database/app_database.dart';
import 'repositories/exercise_repository.dart';
import 'repositories/rest_timer_store.dart';
import 'repositories/settings_repository.dart';
import 'repositories/workout_repository.dart';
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

/// The clock. Tests override it to control time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final workoutRepositoryProvider = Provider<WorkoutRepository>(
  (ref) => WorkoutRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Id of the workout in progress, or null.
final activeWorkoutIdProvider = StreamProvider<String?>(
  (ref) => ref.watch(workoutRepositoryProvider).watchActiveId(),
);

final workoutSessionProvider = StreamProvider.family<WorkoutSession?, String>(
  (ref, id) => ref.watch(workoutRepositoryProvider).watchSession(id),
);

/// Last time's sets for an exercise. Re-read whenever a screen needs it
/// again, so a workout you just finished shows up next time.
final previousSetsProvider = FutureProvider.autoDispose
    .family<List<PreviousSet>, String>(
      (ref, exerciseId) =>
          ref.watch(workoutRepositoryProvider).previousSets(exerciseId),
    );

final restTimerStoreProvider = Provider<RestTimerStore>(
  (ref) => RestTimerStore(ref.watch(databaseProvider)),
);

/// Notifications for the rest timer. Tests use SilentRestAlerts.
final restAlertsProvider = Provider<RestAlerts>(
  (ref) => NotificationRestAlerts(),
);
