import '../exercise/exercise.dart';
import 'set_format.dart';
import 'set_type.dart';

/// One set in a workout. Weights in kg, times in UTC.
class WorkoutSetEntry {
  const WorkoutSetEntry({
    required this.id,
    required this.sortOrder,
    this.type = SetType.normal,
    this.weightKg,
    this.reps,
    this.rpe,
    this.durationS,
    this.distanceM,
    this.completedAt,
  });

  final String id;
  final int sortOrder;
  final SetType type;
  final double? weightKg;
  final int? reps;
  final double? rpe;
  final int? durationS;
  final double? distanceM;
  final DateTime? completedAt;

  bool get isCompleted => completedAt != null;

  SetValues get values => SetValues(
    weightKg: weightKg,
    reps: reps,
    durationS: durationS,
    distanceM: distanceM,
  );
}

/// An exercise inside a workout, with its sets in order.
class WorkoutExerciseEntry {
  const WorkoutExerciseEntry({
    required this.id,
    required this.exercise,
    required this.sortOrder,
    this.supersetGroup,
    this.notes,
    this.sets = const [],
  });

  final String id;
  final Exercise exercise;
  final int sortOrder;

  /// Entries with the same group id form a superset; null = not grouped.
  final String? supersetGroup;
  final String? notes;
  final List<WorkoutSetEntry> sets;
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.name,
    required this.startedAt,
    this.endedAt,
    this.notes,
    this.isActive = false,
    this.exercises = const [],
  });

  final String id;
  final String name;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String? notes;
  final bool isActive;
  final List<WorkoutExerciseEntry> exercises;

  WorkoutExerciseEntry? entry(String workoutExerciseId) {
    for (final e in exercises) {
      if (e.id == workoutExerciseId) return e;
    }
    return null;
  }
}

/// A completed set from your last workout with that exercise.
class PreviousSet {
  const PreviousSet({required this.type, required this.values});

  final SetType type;
  final SetValues values;
}
