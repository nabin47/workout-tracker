import '../settings/app_settings.dart';

/// Plates on one side of the bar, heaviest first.
class PlateLoad {
  const PlateLoad({required this.totalKg, required this.perSideKg});

  /// Bar plus both sides.
  final double totalKg;
  final List<double> perSideKg;
}

enum PlateStatus {
  /// The target can be loaded exactly.
  exact,

  /// Not exactly loadable; see [PlateResult.below] and [PlateResult.above].
  approximate,

  /// The target is lighter than the empty bar.
  belowBar,
}

class PlateResult {
  const PlateResult({
    required this.status,
    required this.targetKg,
    required this.below,
    this.above,
  });

  final PlateStatus status;
  final double targetKg;

  /// The heaviest load not over the target (the bar alone at worst).
  /// For [PlateStatus.exact] this is the answer.
  final PlateLoad below;

  /// The lightest load over the target, if your plates can reach it.
  final PlateLoad? above;
}

// Work in milligrams so lb plates (stored as converted kg) add up without
// floating-point drift. Loads within a gram count as equal.
int _mg(double kg) => (kg * 1e6).round();
double _kg(int mg) => mg / 1e6;
const _tolerance = 1000; // 1 g
const _maxNodes = 200000;

/// Works out which plates to put on each side of the bar for [targetKg].
///
/// Uses only the plates you own ([plates] counts pairs, one per side).
/// Prefers the fewest plates when several combinations give the same load.
PlateResult calculatePlates({
  required double targetKg,
  required double barKg,
  required List<PlateStock> plates,
}) {
  final bar = PlateLoad(totalKg: barKg, perSideKg: const []);
  if (_mg(targetKg) < _mg(barKg) - _tolerance) {
    return PlateResult(
      status: PlateStatus.belowBar,
      targetKg: targetKg,
      below: bar,
    );
  }

  final sizes = [
    for (final p in AppSettings.sortPlates(plates))
      if (p.weightKg > 0 && p.pairs > 0) (mg: _mg(p.weightKg), max: p.pairs),
  ];
  // Per side, in milligrams. Halve the difference once, not per plate.
  final side = ((_mg(targetKg) - _mg(barKg)) / 2).round();

  final below = _search(sizes, side, overshoot: false);
  final belowMg = below.fold(0, (a, b) => a + b);
  PlateLoad load(List<int> perSide) => PlateLoad(
    totalKg: barKg + 2 * _kg(perSide.fold(0, (a, b) => a + b)),
    perSideKg: [for (final mg in perSide) _kg(mg)],
  );

  if ((side - belowMg).abs() <= _tolerance) {
    return PlateResult(
      status: PlateStatus.exact,
      targetKg: targetKg,
      below: load(below),
    );
  }
  final above = _search(sizes, side, overshoot: true);
  final aboveMg = above.fold(0, (a, b) => a + b);
  return PlateResult(
    status: PlateStatus.approximate,
    targetKg: targetKg,
    below: load(below),
    above: aboveMg > side ? load(above) : null,
  );
}

/// Depth-first search over plate counts, heaviest size first.
/// overshoot = false: largest sum ≤ target. true: smallest sum > target.
/// Ties go to fewer plates.
List<int> _search(
  List<({int mg, int max})> sizes,
  int target, {
  required bool overshoot,
}) {
  var best = <int>[];
  int? bestSum;
  var nodes = 0;

  bool better(int sum, int count) {
    if (overshoot) {
      if (sum <= target + _tolerance) return false;
      if (bestSum == null) return true;
      return sum < bestSum! || (sum == bestSum && count < best.length);
    }
    if (sum > target + _tolerance) return false;
    if (bestSum == null) return true;
    final closer =
        (target - sum).abs() < (target - bestSum!).abs() - _tolerance;
    final same =
        ((target - sum).abs() - (target - bestSum!).abs()).abs() <= _tolerance;
    return closer || (same && count < best.length);
  }

  void visit(int i, int sum, List<int> chosen) {
    if (++nodes > _maxNodes) return;
    if (better(sum, chosen.length)) {
      bestSum = sum;
      best = [...chosen];
    }
    if (i == sizes.length) return;
    // Once over the target, adding more only gets worse in either mode.
    if (sum > target + _tolerance) return;
    final size = sizes[i];
    final room = target + _tolerance - sum;
    var limit = overshoot ? room ~/ size.mg + 1 : room ~/ size.mg;
    if (limit > size.max) limit = size.max;
    // Try more of the heavier plate first: finds good answers early.
    for (var n = limit; n >= 0; n--) {
      for (var k = 0; k < n; k++) {
        chosen.add(size.mg);
      }
      visit(i + 1, sum + n * size.mg, chosen);
      chosen.length -= n;
    }
  }

  visit(0, 0, []);
  return best;
}
