import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'workouts_dao.g.dart';

/// One row of the full-workout join: the workout, and optionally one
/// exercise entry, its exercise and one of its sets.
typedef WorkoutJoinRow = ({
  WorkoutRow workout,
  WorkoutExerciseRow? entry,
  ExerciseRow? exercise,
  WorkoutSetRow? set,
});

@DriftAccessor(tables: [Workouts, WorkoutExercises, WorkoutSets, Exercises])
class WorkoutsDao extends DatabaseAccessor<AppDatabase>
    with _$WorkoutsDaoMixin {
  WorkoutsDao(super.attachedDatabase);

  SimpleSelectStatement<$WorkoutsTable, WorkoutRow> _active() =>
      select(workouts)
        ..where((w) => w.isActive.equals(true) & w.deletedAt.isNull())
        ..orderBy([(w) => OrderingTerm.desc(w.startedAt)])
        ..limit(1);

  Stream<WorkoutRow?> watchActive() => _active().watchSingleOrNull();

  Future<WorkoutRow?> getActive() => _active().getSingleOrNull();

  /// Everything about one workout in a single reactive query.
  Stream<List<WorkoutJoinRow>> watchWorkoutRows(String workoutId) {
    final query =
        select(workouts).join([
            leftOuterJoin(
              workoutExercises,
              workoutExercises.workoutId.equalsExp(workouts.id),
            ),
            leftOuterJoin(
              exercises,
              exercises.id.equalsExp(workoutExercises.exerciseId),
            ),
            leftOuterJoin(
              workoutSets,
              workoutSets.workoutExerciseId.equalsExp(workoutExercises.id),
            ),
          ])
          ..where(workouts.id.equals(workoutId))
          ..orderBy([
            OrderingTerm.asc(workoutExercises.sortOrder),
            OrderingTerm.asc(workoutSets.sortOrder),
          ]);
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          (
            workout: r.readTable(workouts),
            entry: r.readTableOrNull(workoutExercises),
            exercise: r.readTableOrNull(exercises),
            set: r.readTableOrNull(workoutSets),
          ),
      ],
    );
  }

  /// Completed sets from the most recent finished workout containing
  /// [exerciseId], in order. Empty when you have never done it.
  Future<List<WorkoutSetRow>> lastCompletedSets(String exerciseId) async {
    final lastEntry =
        await (select(workoutExercises).join([
                innerJoin(
                  workouts,
                  workouts.id.equalsExp(workoutExercises.workoutId),
                ),
              ])
              ..where(
                workoutExercises.exerciseId.equals(exerciseId) &
                    workouts.isActive.equals(false) &
                    workouts.deletedAt.isNull() &
                    workouts.endedAt.isNotNull(),
              )
              ..orderBy([
                OrderingTerm.desc(workouts.startedAt),
                OrderingTerm.desc(workoutExercises.sortOrder),
              ])
              ..limit(1))
            .map((r) => r.readTable(workoutExercises))
            .getSingleOrNull();
    if (lastEntry == null) return const [];
    return (select(workoutSets)
          ..where(
            (s) =>
                s.workoutExerciseId.equals(lastEntry.id) &
                s.completedAt.isNotNull(),
          )
          ..orderBy([(s) => OrderingTerm.asc(s.sortOrder)]))
        .get();
  }

  Future<List<WorkoutExerciseRow>> entriesOf(String workoutId) =>
      (select(workoutExercises)
            ..where((e) => e.workoutId.equals(workoutId))
            ..orderBy([(e) => OrderingTerm.asc(e.sortOrder)]))
          .get();

  Future<List<WorkoutSetRow>> setsOf(String workoutExerciseId) =>
      (select(workoutSets)
            ..where((s) => s.workoutExerciseId.equals(workoutExerciseId))
            ..orderBy([(s) => OrderingTerm.asc(s.sortOrder)]))
          .get();

  Future<WorkoutExerciseRow?> entry(String id) => (select(
    workoutExercises,
  )..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<WorkoutSetRow?> setById(String id) =>
      (select(workoutSets)..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<void> updateWorkout(String id, WorkoutsCompanion c) =>
      (update(workouts)..where((w) => w.id.equals(id))).write(c);

  Future<void> updateEntry(String id, WorkoutExercisesCompanion c) =>
      (update(workoutExercises)..where((e) => e.id.equals(id))).write(c);

  Future<void> updateSet(String id, WorkoutSetsCompanion c) =>
      (update(workoutSets)..where((s) => s.id.equals(id))).write(c);
}
