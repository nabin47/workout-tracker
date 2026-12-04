/// How sets of an exercise are measured. Decides which inputs the live
/// workout shows. The enum `name` is stored in the database.
enum ExerciseType {
  weightReps('Weight × reps', hasWeight: true, hasReps: true),
  bodyweightReps('Bodyweight reps', hasReps: true),
  weightedBodyweight('Weighted bodyweight', hasWeight: true, hasReps: true),
  assistedBodyweight('Assisted bodyweight', hasWeight: true, hasReps: true),
  duration('Duration', hasDuration: true),
  distanceDuration('Distance + duration', hasDistance: true, hasDuration: true),
  weightDistance('Weight + distance', hasWeight: true, hasDistance: true),
  repsOnly('Reps only', hasReps: true);

  const ExerciseType(
    this.label, {
    this.hasWeight = false,
    this.hasReps = false,
    this.hasDuration = false,
    this.hasDistance = false,
  });

  final String label;

  /// Which values a set of this type records.
  final bool hasWeight;
  final bool hasReps;
  final bool hasDuration;
  final bool hasDistance;

  static ExerciseType fromName(String name) =>
      values.firstWhere((t) => t.name == name, orElse: () => weightReps);
}
