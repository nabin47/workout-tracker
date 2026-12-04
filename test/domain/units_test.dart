import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/domain/units.dart';

void main() {
  test('kg and lb round-trip exactly enough', () {
    expect(kgToLb(1), closeTo(2.20462262, 1e-8));
    expect(lbToKg(45), closeTo(20.41165665, 1e-8));
    for (final v in <double>[0, 1.25, 20, 100, 227.5]) {
      expect(lbToKg(kgToLb(v)), closeTo(v, 1e-9));
    }
  });

  test('kgTo and kgFrom respect the unit', () {
    expect(kgTo(WeightUnit.kg, 20), 20);
    expect(kgFrom(WeightUnit.kg, 20), 20);
    expect(kgTo(WeightUnit.lb, lbToKg(45)), closeTo(45, 1e-9));
    expect(kgFrom(WeightUnit.lb, 45), closeTo(20.4116567, 1e-6));
  });

  test('formatNumber trims trailing zeros', () {
    expect(formatNumber(20), '20');
    expect(formatNumber(2.5), '2.5');
    expect(formatNumber(1.25), '1.25');
    expect(formatNumber(1.255), '1.25'); // toStringAsFixed rounding
    expect(formatNumber(0.004), '0');
    expect(formatNumber(-0.001), '0');
    expect(formatNumber(100.10), '100.1');
  });

  test('formatWeight shows lb values for kg storage', () {
    expect(formatWeight(lbToKg(45), WeightUnit.lb), '45');
    expect(formatWeight(20, WeightUnit.kg, withUnit: true), '20 kg');
    expect(formatWeight(20, WeightUnit.lb, withUnit: true), '44.09 lb');
  });

  test('parseWeightInput accepts comma decimals and rejects junk', () {
    expect(parseWeightInput('2,5'), 2.5);
    expect(parseWeightInput(' 20 '), 20);
    expect(parseWeightInput(''), isNull);
    expect(parseWeightInput('abc'), isNull);
    expect(parseWeightInput('-5'), isNull);
    expect(parseWeightInput('NaN'), isNull);
    expect(parseWeightInput('Infinity'), isNull);
  });

  test('WeightUnit.fromName falls back to kg', () {
    expect(WeightUnit.fromName('lb'), WeightUnit.lb);
    expect(WeightUnit.fromName('stone'), WeightUnit.kg);
  });
}
