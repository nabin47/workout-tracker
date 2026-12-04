import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/domain/exercise/equipment.dart';
import 'package:liftlog/domain/exercise/exercise.dart';
import 'package:liftlog/domain/exercise/exercise_search.dart';
import 'package:liftlog/domain/exercise/exercise_type.dart';
import 'package:liftlog/domain/exercise/muscle_group.dart';

Exercise ex(
  String name, {
  MuscleGroup muscle = MuscleGroup.chest,
  Equipment equipment = Equipment.barbell,
  bool archived = false,
}) => Exercise(
  id: name,
  name: name,
  type: ExerciseType.weightReps,
  equipment: equipment,
  primaryMuscle: muscle,
  archived: archived,
);

void main() {
  final all = [
    ex('Barbell Bench Press - Medium Grip'),
    ex('Dumbbell Bench Press', equipment: Equipment.dumbbell),
    ex('Incline Dumbbell Press', equipment: Equipment.dumbbell),
    ex('Pull-Up', muscle: MuscleGroup.lats, equipment: Equipment.bodyweight),
    ex(
      'Wide-Grip Lat Pulldown',
      muscle: MuscleGroup.lats,
      equipment: Equipment.cable,
    ),
    ex('Barbell Squat', muscle: MuscleGroup.quads),
    ex('Old Press', archived: true),
  ];

  List<String> names(ExerciseQuery q) =>
      searchExercises(all, q).map((e) => e.name).toList();

  test('empty query lists active exercises alphabetically', () {
    expect(names(const ExerciseQuery()), [
      'Barbell Bench Press - Medium Grip',
      'Barbell Squat',
      'Dumbbell Bench Press',
      'Incline Dumbbell Press',
      'Pull-Up',
      'Wide-Grip Lat Pulldown',
    ]);
  });

  test('all words must match, in any order, case-insensitive', () {
    expect(names(const ExerciseQuery(text: 'PRESS dumbbell')), [
      'Dumbbell Bench Press',
      'Incline Dumbbell Press',
    ]);
    expect(names(const ExerciseQuery(text: 'bench xyz')), isEmpty);
  });

  test('hyphens and spaces are ignored', () {
    expect(names(const ExerciseQuery(text: 'pullup')), ['Pull-Up']);
    expect(names(const ExerciseQuery(text: 'pull up')), ['Pull-Up']);
    expect(names(const ExerciseQuery(text: 'wide grip')), [
      'Wide-Grip Lat Pulldown',
    ]);
  });

  test('names starting with the query rank first', () {
    expect(names(const ExerciseQuery(text: 'pull')), [
      'Pull-Up',
      'Wide-Grip Lat Pulldown',
    ]);
    // "Press" is a later word in every name here, so ties are alphabetical.
    expect(names(const ExerciseQuery(text: 'press')), [
      'Barbell Bench Press - Medium Grip',
      'Dumbbell Bench Press',
      'Incline Dumbbell Press',
    ]);
  });

  test('muscle and equipment filters combine', () {
    expect(names(const ExerciseQuery(muscles: {MuscleGroup.lats})), [
      'Pull-Up',
      'Wide-Grip Lat Pulldown',
    ]);
    expect(
      names(
        const ExerciseQuery(
          muscles: {MuscleGroup.chest},
          equipment: {Equipment.dumbbell},
        ),
      ),
      ['Dumbbell Bench Press', 'Incline Dumbbell Press'],
    );
  });

  test('archived exercises only show in the archived view', () {
    expect(names(const ExerciseQuery(text: 'old')), isEmpty);
    expect(names(const ExerciseQuery(archived: true)), ['Old Press']);
  });

  test('isEmpty ignores whitespace', () {
    expect(const ExerciseQuery(text: '  ').isEmpty, isTrue);
    expect(const ExerciseQuery(muscles: {MuscleGroup.abs}).isEmpty, isFalse);
  });

  group('splitRecent', () {
    final results = searchExercises(all, const ExerciseQuery());

    test('keeps recent order and removes them from the rest', () {
      final split = splitRecent(results, [
        'Pull-Up',
        'missing',
        'Barbell Squat',
      ]);
      expect(split.recent.map((e) => e.name), ['Pull-Up', 'Barbell Squat']);
      expect(split.others.length, results.length - 2);
      expect(split.others.any((e) => e.name == 'Pull-Up'), isFalse);
    });

    test('respects the limit', () {
      final ids = results.map((e) => e.id).toList();
      expect(splitRecent(results, ids, limit: 2).recent.length, 2);
    });

    test('no history means no recent section', () {
      final split = splitRecent(results, const []);
      expect(split.recent, isEmpty);
      expect(split.others, results);
    });
  });
}
