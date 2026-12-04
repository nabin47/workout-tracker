import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/domain/exercise/equipment.dart';
import 'package:liftlog/domain/exercise/exercise.dart';
import 'package:liftlog/domain/exercise/exercise_draft.dart';
import 'package:liftlog/domain/exercise/exercise_type.dart';
import 'package:liftlog/domain/exercise/muscle_group.dart';

Exercise ex(String id, String name, {bool archived = false}) => Exercise(
  id: id,
  name: name,
  type: ExerciseType.weightReps,
  equipment: Equipment.barbell,
  primaryMuscle: MuscleGroup.chest,
  archived: archived,
);

void main() {
  final existing = [
    ex('1', 'Bench Press'),
    ex('2', 'Old Lift', archived: true),
  ];

  test('rejects empty and too-long names', () {
    expect(validateExerciseName('   ', existing), 'Enter a name');
    expect(validateExerciseName('x' * 121, existing), isNotNull);
    expect(validateExerciseName('x' * 120, existing), isNull);
  });

  test('rejects duplicates, ignoring case and spacing', () {
    expect(
      validateExerciseName(' bench   PRESS ', existing),
      'An exercise with this name already exists',
    );
    expect(
      validateExerciseName('old lift', existing),
      'An archived exercise already has this name',
    );
  });

  test('allows keeping your own name when editing', () {
    expect(
      validateExerciseName('Bench Press', existing, editingId: '1'),
      isNull,
    );
  });

  test('normalized trims and de-duplicates muscles', () {
    const d = ExerciseDraft(
      name: '  Cable   Fly ',
      type: ExerciseType.weightReps,
      equipment: Equipment.cable,
      primaryMuscle: MuscleGroup.chest,
      secondaryMuscles: [
        MuscleGroup.shoulders,
        MuscleGroup.chest,
        MuscleGroup.shoulders,
      ],
      notes: '  slow ',
    );
    final n = d.normalized();
    expect(n.name, 'Cable Fly');
    expect(n.secondaryMuscles, [MuscleGroup.shoulders]);
    expect(n.notes, 'slow');
  });
}
