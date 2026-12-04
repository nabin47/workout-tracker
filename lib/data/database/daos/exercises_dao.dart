import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'exercises_dao.g.dart';

@DriftAccessor(tables: [Exercises, WorkoutExercises, Workouts])
class ExercisesDao extends DatabaseAccessor<AppDatabase>
    with _$ExercisesDaoMixin {
  ExercisesDao(super.attachedDatabase);

  /// Every exercise, archived ones included (the UI filters them).
  Stream<List<ExerciseRow>> watchAll() => select(exercises).watch();

  Stream<ExerciseRow?> watchById(String id) =>
      (select(exercises)..where((e) => e.id.equals(id))).watchSingleOrNull();

  Future<ExerciseRow?> getById(String id) =>
      (select(exercises)..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<int> countAll() async {
    final count = exercises.id.count();
    final row = await (selectOnly(exercises)..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  Future<void> insertExercise(ExercisesCompanion row) =>
      into(exercises).insert(row);

  Future<void> updateExercise(String id, ExercisesCompanion changes) =>
      (update(exercises)..where((e) => e.id.equals(id))).write(changes);

  /// IDs of exercises from non-deleted workouts, most recently used first.
  Stream<List<String>> watchRecentlyUsedIds({int limit = 20}) {
    final lastUsed = workouts.startedAt.max();
    final query =
        selectOnly(workoutExercises).join([
            innerJoin(
              workouts,
              workouts.id.equalsExp(workoutExercises.workoutId),
            ),
          ])
          ..addColumns([workoutExercises.exerciseId, lastUsed])
          ..where(workouts.deletedAt.isNull())
          ..groupBy([workoutExercises.exerciseId])
          ..orderBy([OrderingTerm.desc(lastUsed)])
          ..limit(limit);
    return query.watch().map(
      (rows) => [for (final r in rows) r.read(workoutExercises.exerciseId)!],
    );
  }
}
