import 'package:drift/drift.dart';

import '../../domain/exercise/exercise.dart';
import '../../domain/exercise/exercise_draft.dart';
import '../database/app_database.dart';
import '../database/tables.dart';

class ExerciseRepository {
  ExerciseRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  DateTime _now() => _clock().toUtc();

  Stream<List<Exercise>> watchAll() =>
      _db.exercisesDao.watchAll().map((rows) => rows.map(toDomain).toList());

  Stream<Exercise?> watchById(String id) => _db.exercisesDao
      .watchById(id)
      .map((row) => row == null ? null : toDomain(row));

  Future<Exercise?> getById(String id) async {
    final row = await _db.exercisesDao.getById(id);
    return row == null ? null : toDomain(row);
  }

  Stream<List<String>> watchRecentlyUsedIds() =>
      _db.exercisesDao.watchRecentlyUsedIds();

  /// Saves a new custom exercise and returns its id.
  Future<String> createCustom(ExerciseDraft draft) async {
    final d = draft.normalized();
    final id = newId();
    final now = _now();
    await _db.exercisesDao.insertExercise(
      ExercisesCompanion.insert(
        id: Value(id),
        name: d.name,
        type: d.type,
        equipment: d.equipment,
        primaryMuscle: d.primaryMuscle,
        secondaryMuscles: Value(d.secondaryMuscles),
        notes: Value(d.notes.isEmpty ? null : d.notes),
        isCustom: const Value(true),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    return id;
  }

  /// Updates a custom exercise. Library exercises can't be edited.
  Future<void> updateCustom(String id, ExerciseDraft draft) async {
    final existing = await _db.exercisesDao.getById(id);
    if (existing == null) throw StateError('Exercise $id not found');
    if (!existing.isCustom) {
      throw StateError('Library exercises cannot be edited');
    }
    final d = draft.normalized();
    await _db.exercisesDao.updateExercise(
      id,
      ExercisesCompanion(
        name: Value(d.name),
        type: Value(d.type),
        equipment: Value(d.equipment),
        primaryMuscle: Value(d.primaryMuscle),
        secondaryMuscles: Value(d.secondaryMuscles),
        notes: Value(d.notes.isEmpty ? null : d.notes),
        updatedAt: Value(_now()),
      ),
    );
  }

  /// Hides or restores an exercise. Archived exercises keep their history.
  Future<void> setArchived(String id, bool archived) =>
      _db.exercisesDao.updateExercise(
        id,
        ExercisesCompanion(archived: Value(archived), updatedAt: Value(_now())),
      );

  /// Per-exercise rest time; null goes back to the default from settings.
  Future<void> setDefaultRest(String id, int? seconds) =>
      _db.exercisesDao.updateExercise(
        id,
        ExercisesCompanion(
          defaultRestSeconds: Value(seconds),
          updatedAt: Value(_now()),
        ),
      );

  static Exercise toDomain(ExerciseRow r) => Exercise(
    id: r.id,
    name: r.name,
    type: r.type,
    equipment: r.equipment,
    primaryMuscle: r.primaryMuscle,
    secondaryMuscles: r.secondaryMuscles,
    instructions: r.instructions,
    category: r.category,
    imageAsset: r.image,
    notes: r.notes,
    isCustom: r.isCustom,
    archived: r.archived,
    defaultRestSeconds: r.defaultRestSeconds,
  );
}
