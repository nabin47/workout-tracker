/// Estimated one-rep max formulas.
enum OneRmFormula { epley, brzycki }

/// Estimated 1RM for [weightKg] lifted for [reps].
///
/// Epley: w × (1 + r/30). Brzycki: w × 36 / (37 − r).
/// A single rep returns the weight itself (that *is* your 1RM; raw Epley
/// would add 3%). Returns null when there is nothing to estimate: no reps,
/// no weight, or Brzycki at 37+ reps where the formula breaks down.
double? estimateOneRm(
  double weightKg,
  int reps, {
  OneRmFormula formula = OneRmFormula.epley,
}) {
  if (reps < 1 || weightKg <= 0) return null;
  if (reps == 1) return weightKg;
  return switch (formula) {
    OneRmFormula.epley => weightKg * (1 + reps / 30),
    OneRmFormula.brzycki => reps >= 37 ? null : weightKg * 36 / (37 - reps),
  };
}
