import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/data/database/app_database.dart';
import 'package:liftlog/data/repositories/exercise_repository.dart';
import 'package:liftlog/data/repositories/rest_timer_store.dart';
import 'package:liftlog/data/repositories/workout_repository.dart';
import 'package:liftlog/domain/exercise/equipment.dart';
import 'package:liftlog/domain/exercise/exercise_draft.dart';
import 'package:liftlog/domain/exercise/exercise_type.dart';
import 'package:liftlog/domain/exercise/muscle_group.dart';
import 'package:liftlog/domain/workout/set_format.dart';
import 'package:liftlog/domain/workout/set_type.dart';
import 'package:liftlog/domain/workout/warmup.dart';
import 'package:liftlog/domain/workout/workout.dart';

import '../helpers/test_database.dart';

ExerciseDraft draft(String name) => ExerciseDraft(
  name: name,
  type: ExerciseType.weightReps,
  equipment: Equipment.barbell,
  primaryMuscle: MuscleGroup.chest,
);

void main() {
  late AppDatabase db;
  late WorkoutRepository repo;
  late String bench, row, curl;
  var now = DateTime.utc(2026, 12, 4, 9);

  setUp(() async {
    now = DateTime.utc(2026, 12, 4, 9);
    db = newTestDatabase();
    repo = WorkoutRepository(db, clock: () => now);
    final exercises = ExerciseRepository(db);
    bench = await exercises.createCustom(draft('Bench'));
    row = await exercises.createCustom(draft('Row'));
    curl = await exercises.createCustom(draft('Curl'));
  });
  tearDown(() => db.close());

  Future<WorkoutSession> session(String id) async =>
      (await repo.watchSession(id).first)!;

  test('start: one active workout at a time, named by time of day', () async {
    final id = await repo.startEmpty();
    expect(await repo.startEmpty(), id);
    final w = await session(id);
    expect(w.isActive, isTrue);
    expect(w.exercises, isEmpty);
    expect(w.startedAt, now);
    expect(w.name, endsWith('workout'));
  });

  test('add exercises: one empty set each the first time', () async {
    final id = await repo.startEmpty();
    await repo.addExercises(id, [bench, row]);
    final w = await session(id);
    expect(w.exercises.map((e) => e.exercise.name), ['Bench', 'Row']);
    expect(w.exercises.map((e) => e.sets.length), [1, 1]);
    expect(w.exercises.first.sets.first.isCompleted, isFalse);
  });

  test('editing sets writes immediately', () async {
    final id = await repo.startEmpty();
    await repo.addExercises(id, [bench]);
    var setId = (await session(id)).exercises.first.sets.first.id;
    await repo.setWeight(setId, 100);
    await repo.setReps(setId, 5);
    await repo.setRpe(setId, 8.5);
    await repo.setSetType(setId, SetType.failure);
    await repo.setCompleted(setId, true);
    final s = (await session(id)).exercises.first.sets.first;
    expect(s.weightKg, 100);
    expect(s.reps, 5);
    expect(s.rpe, 8.5);
    expect(s.type, SetType.failure);
    expect(s.completedAt, now);

    await repo.setCompleted(setId, false);
    setId = (await session(id)).exercises.first.sets.first.id;
    expect((await session(id)).exercises.first.sets.first.isCompleted, isFalse);
  });

  test('a workout in progress survives the app being killed', () async {
    final dir = await Directory.systemTemp.createTemp('liftlog_kill');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/liftlog.sqlite');

    final first = AppDatabase(NativeDatabase(file));
    final ex = await ExerciseRepository(first).createCustom(draft('Squat'));
    final r1 = WorkoutRepository(first);
    final id = await r1.startEmpty();
    await r1.addExercises(id, [ex]);
    final setId =
        (await r1.watchSession(id).first)!.exercises.first.sets.first.id;
    await r1.setWeight(setId, 140);
    await r1.setReps(setId, 3);
    await r1.setCompleted(setId, true);
    await r1.addSet((await r1.watchSession(id).first)!.exercises.first.id);
    await RestTimerStore(first).save(
      RestTimerState(
        endsAt: DateTime.utc(2026, 12, 4, 9, 3),
        totalSeconds: 180,
        label: 'Squat',
      ),
    );
    // No finish, no tidy shutdown beyond closing the file handle.
    await first.close();

    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);
    final r2 = WorkoutRepository(reopened);
    expect(await r2.activeId(), id);
    final w = (await r2.watchSession(id).first)!;
    final sets = w.exercises.single.sets;
    expect(sets.length, 2);
    expect(sets.first.weightKg, 140);
    expect(sets.first.reps, 3);
    expect(sets.first.isCompleted, isTrue);
    final timer = await RestTimerStore(reopened).load();
    expect(timer!.label, 'Squat');
    expect(timer.totalSeconds, 180);
  });

  group('finish', () {
    test('drops unticked sets and empty exercises, keeps the rest', () async {
      final id = await repo.startEmpty();
      await repo.addExercises(id, [bench, row, curl]);
      var w = await session(id);
      final benchEntry = w.exercises[0];
      await repo.addSet(benchEntry.id);
      w = await session(id);
      final s1 = w.exercises[0].sets[0].id;
      await repo.setWeight(s1, 100);
      await repo.setReps(s1, 5);
      await repo.setCompleted(s1, true);
      final curlSet = w.exercises[2].sets[0].id;
      await repo.setReps(curlSet, 12);
      await repo.setCompleted(curlSet, true);

      final end = DateTime.utc(2026, 12, 4, 10);
      await repo.finish(
        id,
        name: '  Push day ',
        startedAt: DateTime.utc(2026, 12, 4, 9),
        endedAt: end,
        notes: ' felt strong ',
      );
      w = await session(id);
      expect(w.isActive, isFalse);
      expect(w.name, 'Push day');
      expect(w.notes, 'felt strong');
      expect(w.endedAt, end);
      expect(w.exercises.map((e) => e.exercise.name), ['Bench', 'Curl']);
      expect(w.exercises.map((e) => e.sortOrder), [0, 1]);
      expect(w.exercises.first.sets.length, 1);
      expect(await repo.activeId(), isNull);
    });

    test('previous sets come from the last finished workout only', () async {
      Future<void> log(
        double kg, {
        bool finish = true,
        bool discard = false,
      }) async {
        final id = await repo.startEmpty();
        await repo.addExercises(id, [bench]);
        final w = await session(id);
        final entry = w.exercises.first;
        final sets = entry.sets;
        await repo.setWeight(sets.first.id, kg);
        await repo.setReps(sets.first.id, 5);
        await repo.setCompleted(sets.first.id, true);
        if (discard) {
          await repo.discard(id);
        } else if (finish) {
          now = now.add(const Duration(hours: 1));
          await repo.finish(
            id,
            name: 'W',
            startedAt: w.startedAt,
            endedAt: now,
          );
        }
        now = now.add(const Duration(days: 1));
      }

      expect(await repo.previousSets(bench), isEmpty);
      await log(100);
      await log(105);
      await log(200, discard: true);
      final prev = await repo.previousSets(bench);
      expect(prev.single.values.weightKg, 105);

      // An exercise added again starts with as many sets as last time.
      await log(110, finish: false);
      expect(
        (await repo.previousSets(bench)).single.values.weightKg,
        105,
        reason: 'the active workout is not "previous"',
      );
    });
  });

  test('discard is a soft delete', () async {
    final id = await repo.startEmpty();
    await repo.discard(id);
    expect(await repo.activeId(), isNull);
    final row = await (db.select(db.workouts)).getSingle();
    expect(row.deletedAt, now);
  });

  group('exercises in a workout', () {
    test('reorder, remove and renumber', () async {
      final id = await repo.startEmpty();
      await repo.addExercises(id, [bench, row, curl]);
      var w = await session(id);
      final ids = w.exercises.map((e) => e.id).toList();
      await repo.reorder(id, [ids[2], ids[0], ids[1]]);
      w = await session(id);
      expect(w.exercises.map((e) => e.exercise.name), ['Curl', 'Bench', 'Row']);
      await repo.removeExercise(ids[0]);
      w = await session(id);
      expect(w.exercises.map((e) => e.exercise.name), ['Curl', 'Row']);
      expect(w.exercises.map((e) => e.sortOrder), [0, 1]);
    });

    test('supersets group, move together and dissolve when single', () async {
      final id = await repo.startEmpty();
      await repo.addExercises(id, [bench, row, curl]);
      var w = await session(id);
      final ids = w.exercises.map((e) => e.id).toList();
      await repo.makeSuperset(id, {ids[0], ids[2]});
      w = await session(id);
      expect(w.exercises.map((e) => e.exercise.name), ['Bench', 'Curl', 'Row']);
      expect(w.exercises[0].supersetGroup, isNotNull);
      expect(w.exercises[0].supersetGroup, w.exercises[1].supersetGroup);
      expect(w.exercises[2].supersetGroup, isNull);

      await repo.leaveSuperset(ids[2]);
      w = await session(id);
      expect(w.exercises.every((e) => e.supersetGroup == null), isTrue);
    });

    test('replace keeps the set count and clears values', () async {
      final id = await repo.startEmpty();
      await repo.addExercises(id, [bench]);
      var w = await session(id);
      final entry = w.exercises.first;
      await repo.addSet(entry.id);
      w = await session(id);
      await repo.setWeight(w.exercises.first.sets.first.id, 100);
      await repo.setCompleted(w.exercises.first.sets.first.id, true);
      await repo.replaceExercise(entry.id, row);
      w = await session(id);
      expect(w.exercises.single.exercise.name, 'Row');
      expect(w.exercises.single.sets.length, 2);
      expect(w.exercises.single.sets.first.weightKg, isNull);
      expect(w.exercises.single.sets.first.isCompleted, isFalse);
    });

    test('warm-ups go before the working sets', () async {
      final id = await repo.startEmpty();
      await repo.addExercises(id, [bench]);
      var w = await session(id);
      await repo.addWarmups(w.exercises.first.id, const [
        WarmupSet(20, 10),
        WarmupSet(60, 3),
      ]);
      w = await session(id);
      final sets = w.exercises.first.sets;
      expect(sets.map((s) => s.type), [
        SetType.warmup,
        SetType.warmup,
        SetType.normal,
      ]);
      expect(sets.map((s) => s.weightKg), [20, 60, null]);
    });

    test('fillSet copies only the given values', () async {
      final id = await repo.startEmpty();
      await repo.addExercises(id, [bench]);
      final setId = (await session(id)).exercises.first.sets.first.id;
      await repo.setRpe(setId, 9);
      await repo.fillSet(setId, const SetValues(weightKg: 80, reps: 8));
      final s = (await session(id)).exercises.first.sets.first;
      expect(s.weightKg, 80);
      expect(s.reps, 8);
      expect(s.rpe, 9);
    });

    test('notes on the workout and on an exercise', () async {
      final id = await repo.startEmpty();
      await repo.addExercises(id, [bench]);
      await repo.setWorkoutNotes(id, ' gym was busy ');
      await repo.setEntryNotes(
        (await session(id)).exercises.first.id,
        'seat 4',
      );
      final w = await session(id);
      expect(w.notes, 'gym was busy');
      expect(w.exercises.first.notes, 'seat 4');
    });
  });

  test('rest timer store round-trips and clears', () async {
    final store = RestTimerStore(db);
    expect(await store.load(), isNull);
    await store.save(
      RestTimerState(
        endsAt: DateTime.utc(2026, 12, 4, 9, 2),
        totalSeconds: 120,
        label: 'Bench',
      ),
    );
    final s = (await store.load())!;
    expect(s.endsAt, DateTime.utc(2026, 12, 4, 9, 2));
    expect(s.remainingSeconds(DateTime.utc(2026, 12, 4, 9, 1, 30)), 30);
    expect(s.remainingSeconds(DateTime.utc(2026, 12, 4, 9, 5)), 0);
    await store.clear();
    expect(await store.load(), isNull);
  });

  test('per-exercise rest override', () async {
    final exercises = ExerciseRepository(db);
    await exercises.setDefaultRest(bench, 180);
    expect((await exercises.getById(bench))!.defaultRestSeconds, 180);
    await exercises.setDefaultRest(bench, null);
    expect((await exercises.getById(bench))!.defaultRestSeconds, isNull);
  });
}
