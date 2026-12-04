import '../exercise/exercise_type.dart';
import '../units.dart';

/// Formats seconds as m:ss, or h:mm:ss from an hour up.
String formatDuration(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(sec)}' : '$m:${two(sec)}';
}

/// Parses "90", "1:30" or "1:02:03" into seconds. Null if invalid.
int? parseDurationInput(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  final parts = text.split(':');
  if (parts.length > 3 || parts.any((p) => p.isEmpty)) return null;
  var total = 0;
  for (var i = 0; i < parts.length; i++) {
    final v = int.tryParse(parts[i]);
    if (v == null || v < 0) return null;
    // Minutes and seconds after the first part must be under 60.
    if (i > 0 && v >= 60) return null;
    total = total * 60 + v;
  }
  return total;
}

/// Parses a whole number of reps. Null if invalid.
int? parseRepsInput(String input) {
  final v = int.tryParse(input.trim());
  return v == null || v < 0 || v > 9999 ? null : v;
}

/// Distance input unit for an exercise type: km for cardio, m for carries.
bool usesKilometres(ExerciseType type) => type == ExerciseType.distanceDuration;

/// Converts a typed distance into metres for storage.
double distanceToMetres(ExerciseType type, double value) =>
    usesKilometres(type) ? value * 1000 : value;

/// Converts stored metres into the input unit for [type].
double distanceFromMetres(ExerciseType type, double metres) =>
    usesKilometres(type) ? metres / 1000 : metres;

String distanceSymbol(ExerciseType type) => usesKilometres(type) ? 'km' : 'm';

/// Values of a set, enough to print it. Weights in kg.
class SetValues {
  const SetValues({this.weightKg, this.reps, this.durationS, this.distanceM});

  final double? weightKg;
  final int? reps;
  final int? durationS;
  final double? distanceM;
}

/// Short form of a set for the "previous" column, e.g. "60 × 8",
/// "+20 × 8", "-15 × 6", "1:30", "2.5 km · 12:00", "80 × 40 m".
/// Weights are in [unit] without the unit symbol to stay compact.
String formatSetCompact(ExerciseType type, SetValues v, WeightUnit unit) {
  String w(double kg) => formatWeight(kg, unit);
  final reps = v.reps == null ? '' : '× ${v.reps}';
  return switch (type) {
    ExerciseType.weightReps =>
      '${v.weightKg == null ? '–' : w(v.weightKg!)} $reps',
    ExerciseType.weightedBodyweight =>
      '+${v.weightKg == null ? '0' : w(v.weightKg!)} $reps',
    ExerciseType.assistedBodyweight =>
      '-${v.weightKg == null ? '0' : w(v.weightKg!)} $reps',
    ExerciseType.bodyweightReps || ExerciseType.repsOnly => reps,
    ExerciseType.duration =>
      v.durationS == null ? '–' : formatDuration(v.durationS!),
    ExerciseType.distanceDuration => [
      if (v.distanceM != null)
        '${formatNumber(distanceFromMetres(type, v.distanceM!))} km',
      if (v.durationS != null) formatDuration(v.durationS!),
    ].join(' · '),
    ExerciseType.weightDistance => [
      if (v.weightKg != null) w(v.weightKg!),
      if (v.distanceM != null) '${formatNumber(v.distanceM!)} m',
    ].join(' × '),
  }.trim();
}
