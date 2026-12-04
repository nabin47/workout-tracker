import 'package:drift/drift.dart';

import '../../domain/workout/set_format.dart';
import '../../domain/workout/set_type.dart';
import '../../domain/workout/warmup.dart';
import '../../domain/workout/workout.dart';
import '../../domain/workout/workout_logic.dart';
import '../database/app_database.dart';
import '../database/daos/workouts_dao.dart';
import '../database/tables.dart';
import 'exercise_repository.dart';

/// Reads and writes workouts. Every method writes straight to the database:
/// the live workout screen keeps nothing that isn't saved.
class WorkoutRepository {
  WorkoutRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  WorkoutsDao get _dao => _db.workoutsDao;

  DateTime _now() => _clock().toUtc();

  // ---- Reading ------------------------------------------------------------

  Stream<String?> watchActiveId() =>
      _dao.watchActive().map((w) => w?.id).distinct();

  Future<String?> activeId() async => (await _dao.getActive())?.id;

  Stream<WorkoutSession?> watchSession(String workoutId) =>
      _dao.watchWorkoutRows(workoutId).map(_assemble);

  /// Your last completed sets for [exerciseId], for the previous column.
  Future<List<PreviousSet>> previousSets(String exerciseId) async => [
    for (final s in await _dao.lastCompletedSets(exerciseId))
      PreviousSet(
        type: SetType.fromName(s.setType),
        values: SetValues(
          weightKg: s.weightKg,
          reps: s.reps,
          durationS: s.durationS,
          distanceM: s.distanceM,
        ),
      ),
  ];

  static WorkoutSession? _assemble(List<WorkoutJoinRow> rows) {
    if (rows.isEmpty) return null;
    final w = rows.first.workout;
    final entries = <String, WorkoutExerciseRow>{};
    final exercises = <String, ExerciseRow>{};
    final sets = <String, List<WorkoutSetEntry>>{};
    for (final r in rows) {
      final e = r.entry;
      if (e == null || r.exercise == null) continue;
      entries[e.id] = e;
      exercises[e.id] = r.exercise!;
      final list = sets.putIfAbsent(e.id, () => []);
      final s = r.set;
      if (s != null) {
        list.add(
          WorkoutSetEntry(
            id: s.id,
            sortOrder: s.sortOrder,
            type: SetType.fromName(s.setType),
            weightKg: s.weightKg,
            reps: s.reps,
            rpe: s.rpe,
            durationS: s.durationS,
            distanceM: s.distanceM,
            completedAt: s.completedAt,
          ),
        );
      }
    }
    final ordered = entries.values.toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return WorkoutSession(
      id: w.id,
      name: w.name,
      startedAt: w.startedAt,
      endedAt: w.endedAt,
      notes: w.notes,
      isActive: w.isActive,
      exercises: [
        for (final e in ordered)
          WorkoutExerciseEntry(
            id: e.id,
            exercise: ExerciseRepository.toDomain(exercises[e.id]!),
            sortOrder: e.sortOrder,
            supersetGroup: e.supersetGroup,
            notes: e.notes,
            sets: sets[e.id]!,
          ),
      ],
    );
  }

  // ---- Workout ------------------------------------------------------------

  /// Starts an empty workout, or returns the one already in progress.
  Future<String> startEmpty() => _db.transaction(() async {
    final active = await _dao.getActive();
    if (active != null) return active.id;
    final now = _now();
    final id = newId();
    await _db
        .into(_db.workouts)
        .insert(
          WorkoutsCompanion.insert(
            id: Value(id),
            name: defaultWorkoutName(now.toLocal()),
            startedAt: now,
            isActive: const Value(true),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    return id;
  });

  Future<void> rename(String workoutId, String name) => _dao.updateWorkout(
    workoutId,
    WorkoutsCompanion(name: Value(name.trim()), updatedAt: Value(_now())),
  );

  Future<void> setWorkoutNotes(String workoutId, String notes) =>
      _dao.updateWorkout(
        workoutId,
        WorkoutsCompanion(
          notes: Value(notes.trim().isEmpty ? null : notes.trim()),
          updatedAt: Value(_now()),
        ),
      );

  /// Saves the workout: drops unticked sets and exercises left empty, then
  /// stores the final name, times and notes.
  Future<void> finish(
    String workoutId, {
    required String name,
    required DateTime startedAt,
    required DateTime endedAt,
    String? notes,
  }) => _db.transaction(() async {
    for (final e in await _dao.entriesOf(workoutId)) {
      await (_db.delete(_db.workoutSets)..where(
            (s) => s.workoutExerciseId.equals(e.id) & s.completedAt.isNull(),
          ))
          .go();
      if ((await _dao.setsOf(e.id)).isEmpty) {
        await (_db.delete(
          _db.workoutExercises,
        )..where((x) => x.id.equals(e.id))).go();
      }
    }
    await _renumberEntries(workoutId);
    await _dao.updateWorkout(
      workoutId,
      WorkoutsCompanion(
        name: Value(name.trim().isEmpty ? 'Workout' : name.trim()),
        startedAt: Value(startedAt.toUtc()),
        endedAt: Value(endedAt.toUtc()),
        notes: Value(
          notes == null || notes.trim().isEmpty ? null : notes.trim(),
        ),
        isActive: const Value(false),
        updatedAt: Value(_now()),
      ),
    );
  });

  /// Throws the workout away (soft delete: it can be recovered later).
  Future<void> discard(String workoutId) {
    final now = _now();
    return _dao.updateWorkout(
      workoutId,
      WorkoutsCompanion(
        isActive: const Value(false),
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  // ---- Exercises in the workout ---------------------------------------------

  /// Appends exercises. Each starts with as many sets as last time (same
  /// set types, empty values: last time shows as hints), or one set.
  Future<void> addExercises(String workoutId, List<String> exerciseIds) =>
      _db.transaction(() async {
        var order = (await _dao.entriesOf(workoutId)).length;
        for (final exerciseId in exerciseIds) {
          final entryId = newId();
          await _db
              .into(_db.workoutExercises)
              .insert(
                WorkoutExercisesCompanion.insert(
                  id: Value(entryId),
                  workoutId: workoutId,
                  exerciseId: exerciseId,
                  sortOrder: order++,
                ),
              );
          final previous = await previousSets(exerciseId);
          final types = previous.isEmpty
              ? [SetType.normal]
              : [for (final p in previous) p.type];
          for (var i = 0; i < types.length; i++) {
            await _insertSet(entryId, i, types[i]);
          }
        }
        await _touch(workoutId);
      });

  /// Swaps the exercise but keeps the set count and types; values reset.
  Future<void> replaceExercise(String entryId, String exerciseId) =>
      _db.transaction(() async {
        await _dao.updateEntry(
          entryId,
          WorkoutExercisesCompanion(exerciseId: Value(exerciseId)),
        );
        await (_db.update(
          _db.workoutSets,
        )..where((s) => s.workoutExerciseId.equals(entryId))).write(
          const WorkoutSetsCompanion(
            weightKg: Value(null),
            reps: Value(null),
            rpe: Value(null),
            durationS: Value(null),
            distanceM: Value(null),
            completedAt: Value(null),
          ),
        );
      });

  Future<void> removeExercise(String entryId) => _db.transaction(() async {
    final entry = await _dao.entry(entryId);
    if (entry == null) return;
    await (_db.delete(
      _db.workoutExercises,
    )..where((e) => e.id.equals(entryId))).go();
    await _cleanSupersets(entry.workoutId);
    await _renumberEntries(entry.workoutId);
  });

  /// Saves a new exercise order ([entryIds] lists every entry).
  Future<void> reorder(String workoutId, List<String> entryIds) =>
      _db.transaction(() async {
        for (var i = 0; i < entryIds.length; i++) {
          await _dao.updateEntry(
            entryIds[i],
            WorkoutExercisesCompanion(sortOrder: Value(i)),
          );
        }
      });

  /// Links entries into one superset and moves them next to each other.
  Future<void> makeSuperset(String workoutId, Set<String> entryIds) =>
      _db.transaction(() async {
        if (entryIds.length < 2) return;
        final group = newId();
        for (final id in entryIds) {
          await _dao.updateEntry(
            id,
            WorkoutExercisesCompanion(supersetGroup: Value(group)),
          );
        }
        final order = [for (final e in await _dao.entriesOf(workoutId)) e.id];
        await reorder(workoutId, orderForSuperset(order, entryIds));
        await _cleanSupersets(workoutId);
      });

  Future<void> leaveSuperset(String entryId) => _db.transaction(() async {
    final entry = await _dao.entry(entryId);
    if (entry == null) return;
    await _dao.updateEntry(
      entryId,
      const WorkoutExercisesCompanion(supersetGroup: Value(null)),
    );
    await _cleanSupersets(entry.workoutId);
  });

  Future<void> setEntryNotes(String entryId, String notes) => _dao.updateEntry(
    entryId,
    WorkoutExercisesCompanion(
      notes: Value(notes.trim().isEmpty ? null : notes.trim()),
    ),
  );

  // ---- Sets ---------------------------------------------------------------

  Future<void> addSet(String entryId) async {
    final sets = await _dao.setsOf(entryId);
    final next = sets.isEmpty ? 0 : sets.last.sortOrder + 1;
    await _insertSet(entryId, next, SetType.normal);
  }

  /// Puts warm-up sets before the existing sets of an exercise.
  Future<void> addWarmups(String entryId, List<WarmupSet> warmups) =>
      _db.transaction(() async {
        final existing = await _dao.setsOf(entryId);
        for (var i = 0; i < existing.length; i++) {
          await _dao.updateSet(
            existing[i].id,
            WorkoutSetsCompanion(sortOrder: Value(warmups.length + i)),
          );
        }
        for (var i = 0; i < warmups.length; i++) {
          await _db
              .into(_db.workoutSets)
              .insert(
                WorkoutSetsCompanion.insert(
                  workoutExerciseId: entryId,
                  sortOrder: i,
                  setType: Value(SetType.warmup.name),
                  weightKg: Value(warmups[i].weightKg),
                  reps: Value(warmups[i].reps),
                ),
              );
        }
      });

  Future<void> deleteSet(String setId) =>
      (_db.delete(_db.workoutSets)..where((s) => s.id.equals(setId))).go();

  Future<void> setSetType(String setId, SetType type) =>
      _dao.updateSet(setId, WorkoutSetsCompanion(setType: Value(type.name)));

  Future<void> setWeight(String setId, double? kg) =>
      _dao.updateSet(setId, WorkoutSetsCompanion(weightKg: Value(kg)));

  Future<void> setReps(String setId, int? reps) =>
      _dao.updateSet(setId, WorkoutSetsCompanion(reps: Value(reps)));

  Future<void> setRpe(String setId, double? rpe) =>
      _dao.updateSet(setId, WorkoutSetsCompanion(rpe: Value(rpe)));

  Future<void> setDuration(String setId, int? seconds) =>
      _dao.updateSet(setId, WorkoutSetsCompanion(durationS: Value(seconds)));

  Future<void> setDistance(String setId, double? metres) =>
      _dao.updateSet(setId, WorkoutSetsCompanion(distanceM: Value(metres)));

  /// Fills in values (e.g. from the previous column); only the given ones.
  Future<void> fillSet(String setId, SetValues v) => _dao.updateSet(
    setId,
    WorkoutSetsCompanion(
      weightKg: v.weightKg == null ? const Value.absent() : Value(v.weightKg),
      reps: v.reps == null ? const Value.absent() : Value(v.reps),
      durationS: v.durationS == null
          ? const Value.absent()
          : Value(v.durationS),
      distanceM: v.distanceM == null
          ? const Value.absent()
          : Value(v.distanceM),
    ),
  );

  /// Ticks or unticks a set.
  Future<void> setCompleted(String setId, bool completed) => _dao.updateSet(
    setId,
    WorkoutSetsCompanion(completedAt: Value(completed ? _now() : null)),
  );

  // ---- Helpers ------------------------------------------------------------

  Future<void> _insertSet(String entryId, int order, SetType type) => _db
      .into(_db.workoutSets)
      .insert(
        WorkoutSetsCompanion.insert(
          workoutExerciseId: entryId,
          sortOrder: order,
          setType: Value(type.name),
        ),
      );

  Future<void> _touch(String workoutId) => _dao.updateWorkout(
    workoutId,
    WorkoutsCompanion(updatedAt: Value(_now())),
  );

  Future<void> _renumberEntries(String workoutId) async {
    final entries = await _dao.entriesOf(workoutId);
    for (var i = 0; i < entries.length; i++) {
      if (entries[i].sortOrder != i) {
        await _dao.updateEntry(
          entries[i].id,
          WorkoutExercisesCompanion(sortOrder: Value(i)),
        );
      }
    }
  }

  /// A superset of one isn't a superset: clear groups with a single member.
  Future<void> _cleanSupersets(String workoutId) async {
    final entries = await _dao.entriesOf(workoutId);
    final counts = <String, int>{};
    for (final e in entries) {
      if (e.supersetGroup != null) {
        counts.update(e.supersetGroup!, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    for (final e in entries) {
      if (e.supersetGroup != null && counts[e.supersetGroup] == 1) {
        await _dao.updateEntry(
          e.id,
          const WorkoutExercisesCompanion(supersetGroup: Value(null)),
        );
      }
    }
  }
}
