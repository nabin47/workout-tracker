import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/domain/exercise/equipment.dart';
import 'package:liftlog/domain/exercise/exercise.dart';
import 'package:liftlog/domain/exercise/exercise_type.dart';
import 'package:liftlog/domain/exercise/muscle_group.dart';
import 'package:liftlog/domain/workout/set_format.dart';
import 'package:liftlog/domain/workout/set_type.dart';
import 'package:liftlog/domain/workout/workout.dart';
import 'package:liftlog/domain/workout/workout_logic.dart';

final done = DateTime.utc(2026, 12, 4, 10);

Exercise ex(String id, [ExerciseType type = ExerciseType.weightReps]) =>
    Exercise(
      id: id,
      name: id,
      type: type,
      equipment: Equipment.barbell,
      primaryMuscle: MuscleGroup.chest,
    );

WorkoutSetEntry set(
  String id, {
  SetType type = SetType.normal,
  double? kg,
  int? reps,
  bool completed = true,
  int order = 0,
}) => WorkoutSetEntry(
  id: id,
  sortOrder: order,
  type: type,
  weightKg: kg,
  reps: reps,
  completedAt: completed ? done : null,
);

WorkoutSession session(List<WorkoutExerciseEntry> entries) => WorkoutSession(
  id: 'w',
  name: 'W',
  startedAt: DateTime.utc(2026, 12, 4, 9),
  isActive: true,
  exercises: entries,
);

void main() {
  group('volume and set counts', () {
    final w = session([
      WorkoutExerciseEntry(
        id: 'a',
        exercise: ex('bench'),
        sortOrder: 0,
        sets: [
          set('1', type: SetType.warmup, kg: 20, reps: 10),
          set('2', kg: 100, reps: 5),
          set('3', kg: 100, reps: 5, type: SetType.failure),
          set('4', kg: 100, reps: 5, completed: false),
        ],
      ),
      WorkoutExerciseEntry(
        id: 'b',
        exercise: ex('dips', ExerciseType.weightedBodyweight),
        sortOrder: 1,
        sets: [set('5', kg: 20, reps: 8)],
      ),
      WorkoutExerciseEntry(
        id: 'c',
        exercise: ex('pullup', ExerciseType.bodyweightReps),
        sortOrder: 2,
        sets: [set('6', reps: 10)],
      ),
    ]);

    test('counts completed working sets only', () {
      expect(workoutVolumeKg(w), 100 * 5 * 2 + 20 * 8);
      expect(completedSetCount(w), 4);
    });

    test('summary for finishing', () {
      final s = summarizeWorkout(w, DateTime.utc(2026, 12, 4, 10, 15));
      expect(s.duration, const Duration(hours: 1, minutes: 15));
      expect(s.droppedSets, 1);
      expect(s.droppedExercises, 0);
      expect(s.exerciseCount, 3);
      expect(s.canFinish, isTrue);
    });

    test('nothing completed cannot be finished', () {
      final empty = session([
        WorkoutExerciseEntry(
          id: 'a',
          exercise: ex('bench'),
          sortOrder: 0,
          sets: [set('1', completed: false)],
        ),
      ]);
      final s = summarizeWorkout(empty, DateTime.utc(2026, 12, 4, 10));
      expect(s.canFinish, isFalse);
      expect(s.droppedExercises, 1);
    });
  });

  test('set labels', () {
    expect(
      setLabels([
        set('a', type: SetType.warmup),
        set('b', type: SetType.warmup),
        set('c'),
        set('d'),
        set('e', type: SetType.drop),
        set('f', type: SetType.failure),
        set('g'),
      ]),
      ['W', 'W', '1', '2', 'D', 'F', '4'],
    );
  });

  group('rest after superset', () {
    WorkoutExerciseEntry e(String id, int order, [String? group]) =>
        WorkoutExerciseEntry(
          id: id,
          exercise: ex(id),
          sortOrder: order,
          supersetGroup: group,
        );

    final w = session([e('a', 0, 'g'), e('b', 1, 'g'), e('c', 2)]);

    test('only the last exercise of a superset starts the rest', () {
      expect(restsAfter(w, 'a'), isFalse);
      expect(restsAfter(w, 'b'), isTrue);
    });

    test('ungrouped exercises always rest', () {
      expect(restsAfter(w, 'c'), isTrue);
      expect(restsAfter(w, 'missing'), isFalse);
    });

    test('colour slots follow first appearance', () {
      final w2 = session([e('a', 0, 'g2'), e('b', 1, 'g1'), e('c', 2, 'g2')]);
      expect(supersetColorSlots(w2), {'g2': 0, 'g1': 1});
    });
  });

  test('orderForSuperset pulls members together at the first one', () {
    expect(orderForSuperset(['a', 'b', 'c', 'd'], {'a', 'c'}), [
      'a',
      'c',
      'b',
      'd',
    ]);
    expect(orderForSuperset(['a', 'b', 'c', 'd'], {'d', 'b'}), [
      'a',
      'b',
      'd',
      'c',
    ]);
    expect(orderForSuperset(['a', 'b'], {}), ['a', 'b']);
  });

  test('matchPrevious pairs warm-ups and working sets separately', () {
    const p = [
      PreviousSet(type: SetType.warmup, values: SetValues(weightKg: 20)),
      PreviousSet(type: SetType.normal, values: SetValues(weightKg: 100)),
      PreviousSet(type: SetType.normal, values: SetValues(weightKg: 105)),
    ];
    final m = matchPrevious([
      set('w1', type: SetType.warmup),
      set('w2', type: SetType.warmup),
      set('s1'),
      set('s2', type: SetType.failure),
      set('s3'),
    ], p);
    expect(m['w1']!.values.weightKg, 20);
    expect(m['w2'], isNull);
    expect(m['s1']!.values.weightKg, 100);
    expect(m['s2']!.values.weightKg, 105);
    expect(m['s3'], isNull);
  });

  test('completionProblem', () {
    expect(
      completionProblem(ExerciseType.weightReps, set('a', kg: 60)),
      'Enter the reps first',
    );
    expect(
      completionProblem(ExerciseType.weightReps, set('a', reps: 5)),
      isNull,
      reason: 'an empty weight counts as 0 (e.g. empty bar)',
    );
    expect(
      completionProblem(
        ExerciseType.duration,
        const WorkoutSetEntry(id: 'a', sortOrder: 0),
      ),
      'Enter the time first',
    );
    expect(
      completionProblem(
        ExerciseType.distanceDuration,
        const WorkoutSetEntry(id: 'a', sortOrder: 0, durationS: 60),
      ),
      'Enter the distance first',
    );
  });

  test('defaultWorkoutName by local hour', () {
    expect(defaultWorkoutName(DateTime(2026, 1, 1, 6)), 'Morning workout');
    expect(defaultWorkoutName(DateTime(2026, 1, 1, 13)), 'Afternoon workout');
    expect(defaultWorkoutName(DateTime(2026, 1, 1, 19)), 'Evening workout');
    expect(defaultWorkoutName(DateTime(2026, 1, 1, 23)), 'Night workout');
    expect(defaultWorkoutName(DateTime(2026, 1, 1, 3)), 'Night workout');
  });

  test('validateWorkoutTimes', () {
    final now = DateTime.utc(2026, 12, 4, 12);
    final start = DateTime.utc(2026, 12, 4, 10);
    expect(
      validateWorkoutTimes(start, start.add(const Duration(hours: 1)), now),
      isNull,
    );
    expect(validateWorkoutTimes(start, start, now), isNotNull);
    expect(
      validateWorkoutTimes(start, start.add(const Duration(hours: 25)), now),
      isNotNull,
    );
    expect(
      validateWorkoutTimes(start, now.add(const Duration(hours: 1)), now),
      "The end can't be in the future",
    );
  });

  group('nextUpName', () {
    WorkoutExerciseEntry e(
      String id,
      int order,
      List<WorkoutSetEntry> sets, [
      String? group,
    ]) => WorkoutExerciseEntry(
      id: id,
      exercise: ex(id),
      sortOrder: order,
      supersetGroup: group,
      sets: sets,
    );

    test('same exercise while it has open sets', () {
      final w = session([
        e('bench', 0, [set('1'), set('2', completed: false)]),
        e('row', 1, [set('3', completed: false)]),
      ]);
      expect(nextUpName(w, 'bench', '1'), 'bench');
    });

    test('moves on when the exercise is done', () {
      final w = session([
        e('bench', 0, [set('1'), set('2', completed: false)]),
        e('row', 1, [set('3', completed: false)]),
      ]);
      expect(nextUpName(w, 'bench', '2'), 'row');
    });

    test('superset goes back to its first exercise', () {
      final w = session([
        e('curl', 0, [set('1'), set('2', completed: false)], 'g'),
        e('pushdown', 1, [set('3'), set('4', completed: false)], 'g'),
      ]);
      expect(nextUpName(w, 'pushdown', '4'), 'curl');
    });

    test('empty when everything is done', () {
      final w = session([
        e('bench', 0, [set('1')]),
      ]);
      expect(nextUpName(w, 'bench', '1'), '');
    });
  });

  group('valuesToCopy', () {
    const prev = PreviousSet(
      type: SetType.normal,
      values: SetValues(weightKg: 100, reps: 5),
    );

    test('fills only empty fields', () {
      final v = valuesToCopy(set('a', kg: 105), prev)!;
      expect(v.weightKg, isNull);
      expect(v.reps, 5);
      final merged = withValues(set('a', kg: 105), v);
      expect(merged.weightKg, 105);
      expect(merged.reps, 5);
    });

    test('nothing to copy', () {
      expect(valuesToCopy(set('a', kg: 1, reps: 1), prev), isNull);
      expect(valuesToCopy(set('a'), null), isNull);
    });
  });
}
