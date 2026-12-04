/// One suggested warm-up set.
class WarmupSet {
  const WarmupSet(this.weightKg, this.reps);

  final double weightKg;
  final int reps;

  @override
  bool operator ==(Object other) =>
      other is WarmupSet &&
      (other.weightKg - weightKg).abs() < 1e-6 &&
      other.reps == reps;

  @override
  int get hashCode => Object.hash((weightKg * 1000).round(), reps);

  @override
  String toString() => 'WarmupSet($weightKg × $reps)';
}

/// The standard ramp: empty bar × 10, then 40% × 5, 60% × 3, 80% × 2.
const warmupScheme = [(0.4, 5), (0.6, 3), (0.8, 2)];

/// Warm-up sets leading to [workingKg].
///
/// [startKg] is the lightest useful load: the empty bar for barbell lifts,
/// or 0 for anything else (then there is no "empty bar" set).
/// [roundDown] turns a target into something you can actually load (for a
/// barbell, the plate calculator's best load not over the target).
/// Steps that round to the start weight, to the working weight or to the
/// same load as the step before are skipped.
List<WarmupSet> warmupSets({
  required double workingKg,
  required double startKg,
  required double Function(double targetKg) roundDown,
}) {
  if (workingKg <= 0 || workingKg <= startKg + 1e-6) return const [];
  final sets = <WarmupSet>[];
  if (startKg > 0) sets.add(WarmupSet(startKg, 10));
  var last = startKg;
  for (final (fraction, reps) in warmupScheme) {
    final kg = roundDown(workingKg * fraction);
    if (kg <= last + 1e-6 || kg >= workingKg - 1e-6) continue;
    sets.add(WarmupSet(kg, reps));
    last = kg;
  }
  return sets;
}

/// Rounds down to a multiple of [incrementKg] (e.g. 2.5 kg dumbbells).
double roundDownTo(double kg, double incrementKg) {
  if (incrementKg <= 0) return kg;
  // A small epsilon so 7.4999999 (float noise) counts as 7.5.
  return (kg / incrementKg + 1e-9).floorToDouble() * incrementKg;
}
