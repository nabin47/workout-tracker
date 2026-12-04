import 'equipment.dart';
import 'exercise.dart';
import 'exercise_type.dart';
import 'muscle_group.dart';

/// The editable fields of a custom exercise, as entered in the form.
class ExerciseDraft {
  const ExerciseDraft({
    required this.name,
    required this.type,
    required this.equipment,
    required this.primaryMuscle,
    this.secondaryMuscles = const [],
    this.notes = '',
  });

  factory ExerciseDraft.from(Exercise e) => ExerciseDraft(
    name: e.name,
    type: e.type,
    equipment: e.equipment,
    primaryMuscle: e.primaryMuscle,
    secondaryMuscles: e.secondaryMuscles,
    notes: e.notes ?? '',
  );

  final String name;
  final ExerciseType type;
  final Equipment equipment;
  final MuscleGroup primaryMuscle;
  final List<MuscleGroup> secondaryMuscles;
  final String notes;

  static const maxNameLength = 120;

  /// Trimmed name, single spaces, and the primary muscle removed from the
  /// secondary list (a muscle can't be both).
  ExerciseDraft normalized() => ExerciseDraft(
    name: name.trim().replaceAll(RegExp(r'\s+'), ' '),
    type: type,
    equipment: equipment,
    primaryMuscle: primaryMuscle,
    secondaryMuscles: [
      for (final m in {...secondaryMuscles})
        if (m != primaryMuscle) m,
    ],
    notes: notes.trim(),
  );
}

/// Returns an error message for [name], or null if it is fine.
///
/// [existing] is every exercise; [editingId] is the one being edited, so
/// keeping its own name is allowed. Archived exercises count too: restoring
/// one later would otherwise create a duplicate.
String? validateExerciseName(
  String name,
  Iterable<Exercise> existing, {
  String? editingId,
}) {
  final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (clean.isEmpty) return 'Enter a name';
  if (clean.length > ExerciseDraft.maxNameLength) {
    return 'Keep it under ${ExerciseDraft.maxNameLength} characters';
  }
  final lower = clean.toLowerCase();
  for (final e in existing) {
    if (e.id != editingId && e.name.toLowerCase() == lower) {
      return e.archived
          ? 'An archived exercise already has this name'
          : 'An exercise with this name already exists';
    }
  }
  return null;
}
