import '../exercise/exercise_type.dart';
import 'set_format.dart';
import 'set_type.dart';
import 'workout.dart';

/// Volume of one set in kg: weight × reps for completed, non-warm-up sets
/// of weight-and-reps exercises. Bodyweight and assisted sets count 0
/// because your bodyweight isn't known; weighted bodyweight counts the
/// added weight.
double setVolumeKg(ExerciseType type, WorkoutSetEntry s) {
  if (!s.isCompleted || s.type == SetType.warmup) return 0;
  if (type != ExerciseType.weightReps &&
      type != ExerciseType.weightedBodyweight) {
    return 0;
  }
  return (s.weightKg ?? 0) * (s.reps ?? 0);
}

double workoutVolumeKg(WorkoutSession w) => w.exercises.fold(
  0,
  (sum, e) =>
      sum + e.sets.fold(0.0, (s, set) => s + setVolumeKg(e.exercise.type, set)),
);

/// Completed sets, warm-ups excluded.
int completedSetCount(WorkoutSession w) => w.exercises.fold(
  0,
  (sum, e) =>
      sum +
      e.sets.where((s) => s.isCompleted && s.type != SetType.warmup).length,
);

/// Labels for the set column: W, D, F for special sets; others are
/// numbered 1, 2, 3... (warm-ups and drop sets don't take a number).
List<String> setLabels(List<WorkoutSetEntry> sets) {
  var n = 0;
  return [
    for (final s in sets)
      switch (s.type) {
        SetType.normal => '${++n}',
        SetType.failure => () {
          n++;
          return 'F';
        }(),
        SetType.warmup || SetType.drop => s.type.short,
      },
  ];
}

/// Whether completing a set of [workoutExerciseId] should start the rest
/// timer. In a superset you rest only after the last exercise of the group.
bool restsAfter(WorkoutSession w, String workoutExerciseId) {
  final entry = w.entry(workoutExerciseId);
  if (entry == null) return false;
  final group = entry.supersetGroup;
  if (group == null) return true;
  final members = w.exercises.where((e) => e.supersetGroup == group).toList()
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  return members.last.id == workoutExerciseId;
}

/// Pairs each current set with last time's: warm-ups with warm-ups and
/// working sets with working sets, in order. Missing ones map to null.
Map<String, PreviousSet?> matchPrevious(
  List<WorkoutSetEntry> current,
  List<PreviousSet> previous,
) {
  final prevWarmups = previous.where((p) => p.type == SetType.warmup).toList();
  final prevWorking = previous.where((p) => p.type != SetType.warmup).toList();
  var w = 0, k = 0;
  return {
    for (final s in current)
      s.id: s.type == SetType.warmup
          ? (w < prevWarmups.length ? prevWarmups[w++] : null)
          : (k < prevWorking.length ? prevWorking[k++] : null),
  };
}

/// Why a set can't be ticked yet, or null if it can.
String? completionProblem(ExerciseType type, WorkoutSetEntry s) {
  if (type.hasReps && (s.reps == null || s.reps == 0)) {
    return 'Enter the reps first';
  }
  if (type.hasDuration && !type.hasDistance && (s.durationS ?? 0) == 0) {
    return 'Enter the time first';
  }
  if (type.hasDistance && (s.distanceM ?? 0) == 0) {
    return 'Enter the distance first';
  }
  return null;
}

/// "Morning workout" etc. from the local start time.
String defaultWorkoutName(DateTime localStart) {
  final h = localStart.hour;
  if (h >= 5 && h < 12) return 'Morning workout';
  if (h >= 12 && h < 17) return 'Afternoon workout';
  if (h >= 17 && h < 22) return 'Evening workout';
  return 'Night workout';
}

class FinishSummary {
  const FinishSummary({
    required this.duration,
    required this.volumeKg,
    required this.completedSets,
    required this.exerciseCount,
    required this.droppedSets,
    required this.droppedExercises,
  });

  final Duration duration;
  final double volumeKg;
  final int completedSets;

  /// Exercises with at least one completed set.
  final int exerciseCount;

  /// Unticked sets that finishing will remove.
  final int droppedSets;

  /// Exercises with no completed set, removed on finish.
  final int droppedExercises;

  bool get canFinish => exerciseCount > 0;
}

FinishSummary summarizeWorkout(WorkoutSession w, DateTime end) {
  var dropped = 0, droppedExercises = 0, exercises = 0;
  for (final e in w.exercises) {
    final done = e.sets.where((s) => s.isCompleted).length;
    dropped += e.sets.length - done;
    if (done == 0) {
      droppedExercises++;
    } else {
      exercises++;
    }
  }
  return FinishSummary(
    duration: end.difference(w.startedAt),
    volumeKg: workoutVolumeKg(w),
    completedSets: completedSetCount(w),
    exerciseCount: exercises,
    droppedSets: dropped,
    droppedExercises: droppedExercises,
  );
}

/// Checks edited start/end times. Null when they are fine.
String? validateWorkoutTimes(DateTime start, DateTime end, DateTime now) {
  if (!end.isAfter(start)) return 'The end must be after the start';
  if (end.difference(start) > const Duration(hours: 24)) {
    return 'A workout can last at most 24 hours';
  }
  if (end.isAfter(now.add(const Duration(minutes: 5)))) {
    return "The end can't be in the future";
  }
  return null;
}

/// New exercise order after grouping [memberIds] into a superset: members
/// move to sit together where the first of them was, in their old order.
List<String> orderForSuperset(List<String> order, Set<String> memberIds) {
  final members = order.where(memberIds.contains).toList();
  if (members.isEmpty) return order;
  final result = <String>[];
  for (final id in order) {
    if (id == members.first) {
      result.addAll(members);
    } else if (!memberIds.contains(id)) {
      result.add(id);
    }
  }
  return result;
}

/// Colour slot per superset group, in order of first appearance.
Map<String, int> supersetColorSlots(WorkoutSession w) {
  final slots = <String, int>{};
  for (final e in w.exercises) {
    final g = e.supersetGroup;
    if (g != null && !slots.containsKey(g)) slots[g] = slots.length;
  }
  return slots;
}

/// Name of the exercise you'll do after resting, for the rest timer: the
/// first exercise (in workout order, starting from the current one's
/// superset) that still has an unticked set other than [justCompletedSetId].
/// Empty when everything is done.
String nextUpName(
  WorkoutSession w,
  String workoutExerciseId,
  String justCompletedSetId,
) {
  final entries = [...w.exercises]
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  final current = w.entry(workoutExerciseId);
  if (current == null) return '';
  var start = entries.indexWhere((e) => e.id == workoutExerciseId);
  if (current.supersetGroup != null) {
    start = entries.indexWhere((e) => e.supersetGroup == current.supersetGroup);
  }
  for (final e in entries.skip(start)) {
    final open = e.sets.any(
      (s) => !s.isCompleted && s.id != justCompletedSetId,
    );
    if (open) return e.exercise.name;
  }
  return '';
}

/// What to fill in when you tick an empty set: the previous values for the
/// fields you left empty. Null when there is nothing to copy.
SetValues? valuesToCopy(WorkoutSetEntry set, PreviousSet? previous) {
  if (previous == null) return null;
  final p = previous.values;
  final v = SetValues(
    weightKg: set.weightKg == null ? p.weightKg : null,
    reps: set.reps == null ? p.reps : null,
    durationS: set.durationS == null ? p.durationS : null,
    distanceM: set.distanceM == null ? p.distanceM : null,
  );
  final any =
      v.weightKg != null ||
      v.reps != null ||
      v.durationS != null ||
      v.distanceM != null;
  return any ? v : null;
}

/// [set] with [values] applied on top (non-null fields win).
WorkoutSetEntry withValues(WorkoutSetEntry set, SetValues values) =>
    WorkoutSetEntry(
      id: set.id,
      sortOrder: set.sortOrder,
      type: set.type,
      weightKg: values.weightKg ?? set.weightKg,
      reps: values.reps ?? set.reps,
      rpe: set.rpe,
      durationS: values.durationS ?? set.durationS,
      distanceM: values.distanceM ?? set.distanceM,
      completedAt: set.completedAt,
    );
