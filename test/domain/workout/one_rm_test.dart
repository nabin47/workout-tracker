import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/domain/workout/one_rm.dart';

void main() {
  test('Epley: w × (1 + r/30)', () {
    expect(estimateOneRm(100, 10), closeTo(133.333, 1e-3));
    expect(estimateOneRm(60, 5), closeTo(70, 1e-9));
    expect(estimateOneRm(100, 30), closeTo(200, 1e-9));
  });

  test('Brzycki: w × 36 / (37 − r)', () {
    const f = OneRmFormula.brzycki;
    expect(estimateOneRm(100, 10, formula: f), closeTo(133.333, 1e-3));
    expect(estimateOneRm(100, 5, formula: f), closeTo(112.5, 1e-9));
    expect(estimateOneRm(100, 36, formula: f), closeTo(3600, 1e-9));
    expect(estimateOneRm(100, 37, formula: f), isNull);
  });

  test('one rep is the weight itself in both formulas', () {
    expect(estimateOneRm(140, 1), 140);
    expect(estimateOneRm(140, 1, formula: OneRmFormula.brzycki), 140);
  });

  test('nothing to estimate', () {
    expect(estimateOneRm(100, 0), isNull);
    expect(estimateOneRm(0, 5), isNull);
    expect(estimateOneRm(-5, 5), isNull);
  });

  test('more reps at the same weight never lowers the estimate', () {
    for (final f in OneRmFormula.values) {
      var last = 0.0;
      for (var r = 1; r <= 20; r++) {
        final v = estimateOneRm(80, r, formula: f)!;
        expect(v, greaterThanOrEqualTo(last));
        last = v;
      }
    }
  });
}
