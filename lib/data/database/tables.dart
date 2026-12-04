import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/exercise/equipment.dart';
import '../../domain/exercise/exercise_type.dart';
import '../../domain/exercise/muscle_group.dart';
import 'converters.dart';

// Data rules (see CLAUDE.md): IDs are UUID strings, timestamps are UTC,
// weights are kg, workouts and routines are soft-deleted via deleted_at.
// Changing anything here means a schemaVersion bump, a migration and a
// migration test.

const _uuid = Uuid();

String newId() => _uuid.v4();

mixin _UuidPk on Table {
  TextColumn get id => text().clientDefault(newId)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

mixin _Timestamps on Table {
  DateTimeColumn get createdAt =>
      dateTime().clientDefault(() => DateTime.now().toUtc())();
  DateTimeColumn get updatedAt =>
      dateTime().clientDefault(() => DateTime.now().toUtc())();
}

@DataClassName('ExerciseRow')
class Exercises extends Table with _UuidPk, _Timestamps {
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get type => textEnum<ExerciseType>()();
  TextColumn get equipment => textEnum<Equipment>()();
  TextColumn get primaryMuscle => textEnum<MuscleGroup>()();
  TextColumn get secondaryMuscles => text()
      .map(const MuscleListConverter())
      .withDefault(const Constant('[]'))();
  TextColumn get instructions => text()
      .map(const StringListConverter())
      .withDefault(const Constant('[]'))();

  /// Asset path of the bundled photo; null for custom exercises.
  TextColumn get image => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get notes => text().nullable()();

  /// Per-exercise rest override; null means the default from settings.
  IntColumn get defaultRestSeconds => integer().nullable()();

  /// Free Exercise DB id for seeded rows, null for custom exercises.
  TextColumn get sourceId => text().nullable().unique()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

@DataClassName('RoutineFolderRow')
class RoutineFolders extends Table with _UuidPk, _Timestamps {
  TextColumn get name => text().withLength(min: 1, max: 80)();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('RoutineRow')
class Routines extends Table with _UuidPk, _Timestamps {
  TextColumn get folderId => text().nullable().references(
    RoutineFolders,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get notes => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

@DataClassName('RoutineExerciseRow')
class RoutineExercises extends Table with _UuidPk {
  TextColumn get routineId =>
      text().references(Routines, #id, onDelete: KeyAction.cascade)();
  TextColumn get exerciseId => text().references(Exercises, #id)();
  IntColumn get sortOrder => integer()();

  /// Exercises sharing a group id form a superset; null = not grouped.
  TextColumn get supersetGroup => text().nullable()();
  IntColumn get restSeconds => integer().nullable()();
  TextColumn get notes => text().nullable()();

  /// Progression rule as JSON (M6).
  TextColumn get progressionRule => text().nullable()();
}

@DataClassName('RoutineSetRow')
class RoutineSets extends Table with _UuidPk {
  TextColumn get routineExerciseId =>
      text().references(RoutineExercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get sortOrder => integer()();
  TextColumn get setType => text().withDefault(const Constant('normal'))();
  IntColumn get repsMin => integer().nullable()();
  IntColumn get repsMax => integer().nullable()();
  RealColumn get weightKg => real().nullable()();
  RealColumn get rpe => real().nullable()();
  IntColumn get durationS => integer().nullable()();
  RealColumn get distanceM => real().nullable()();
}

@DataClassName('WorkoutRow')
class Workouts extends Table with _UuidPk, _Timestamps {
  TextColumn get name => text()();
  TextColumn get routineId => text().nullable().references(
    Routines,
    #id,
    onDelete: KeyAction.setNull,
  )();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

@DataClassName('WorkoutExerciseRow')
class WorkoutExercises extends Table with _UuidPk {
  TextColumn get workoutId =>
      text().references(Workouts, #id, onDelete: KeyAction.cascade)();
  TextColumn get exerciseId => text().references(Exercises, #id)();
  IntColumn get sortOrder => integer()();
  TextColumn get supersetGroup => text().nullable()();
  TextColumn get notes => text().nullable()();
}

@DataClassName('WorkoutSetRow')
class WorkoutSets extends Table with _UuidPk {
  TextColumn get workoutExerciseId =>
      text().references(WorkoutExercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get sortOrder => integer()();
  TextColumn get setType => text().withDefault(const Constant('normal'))();
  RealColumn get weightKg => real().nullable()();
  IntColumn get reps => integer().nullable()();
  RealColumn get rpe => real().nullable()();
  IntColumn get durationS => integer().nullable()();
  RealColumn get distanceM => real().nullable()();

  /// Null until the set is ticked off.
  DateTimeColumn get completedAt => dateTime().nullable()();
}

/// Rebuildable cache of best results per exercise and record kind (M4).
@DataClassName('PersonalRecordRow')
class PersonalRecords extends Table {
  TextColumn get exerciseId =>
      text().references(Exercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => text()();
  RealColumn get value => real()();
  TextColumn get workoutSetId => text().nullable().references(
    WorkoutSets,
    #id,
    onDelete: KeyAction.setNull,
  )();
  DateTimeColumn get achievedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {exerciseId, kind};
}

@DataClassName('MeasurementRow')
class Measurements extends Table with _UuidPk {
  /// body_weight, body_fat, waist, chest, ... (M5).
  TextColumn get kind => text()();

  /// Stored in canonical units: kg, cm or %.
  RealColumn get value => real()();
  TextColumn get unit => text()();
  DateTimeColumn get takenAt => dateTime()();
}

@DataClassName('ProgressPhotoRow')
class ProgressPhotos extends Table with _UuidPk {
  TextColumn get filePath => text()();
  DateTimeColumn get takenAt => dateTime()();
  TextColumn get note => text().nullable()();
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
