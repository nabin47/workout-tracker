import 'equipment.dart';
import 'exercise_type.dart';
import 'muscle_group.dart';

/// An exercise from the seeded library or created by the user.
class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.type,
    required this.equipment,
    required this.primaryMuscle,
    this.secondaryMuscles = const [],
    this.instructions = const [],
    this.category,
    this.imageAsset,
    this.notes,
    this.isCustom = false,
    this.archived = false,
    this.defaultRestSeconds,
  });

  final String id;
  final String name;
  final ExerciseType type;
  final Equipment equipment;
  final MuscleGroup primaryMuscle;
  final List<MuscleGroup> secondaryMuscles;
  final List<String> instructions;

  /// Source category for seeded exercises (strength, stretching, cardio...).
  final String? category;

  /// Asset path of the exercise photo, if it has one.
  final String? imageAsset;
  final String? notes;
  final bool isCustom;
  final bool archived;

  /// Rest after a set of this exercise; null = the default from settings.
  final int? defaultRestSeconds;

  @override
  String toString() => 'Exercise($name)';
}
