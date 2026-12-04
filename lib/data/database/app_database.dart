import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/exercise/equipment.dart';
import '../../domain/exercise/exercise_type.dart';
import '../../domain/exercise/muscle_group.dart';
import 'converters.dart';
import 'daos/exercises_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/workouts_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Exercises,
    RoutineFolders,
    Routines,
    RoutineExercises,
    RoutineSets,
    Workouts,
    WorkoutExercises,
    WorkoutSets,
    PersonalRecords,
    Measurements,
    ProgressPhotos,
    Settings,
  ],
  daos: [ExercisesDao, SettingsDao, WorkoutsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// The database file on the phone.
  factory AppDatabase.open() => AppDatabase(driftDatabase(name: 'liftlog'));

  /// Bump on every schema change, add the step in [migration], export the
  /// schema (`dart run drift_dev make-migrations`) and add a migration test.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
