import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/domain/settings/app_settings.dart';
import 'package:liftlog/domain/units.dart';
import 'package:liftlog/domain/workout/plates.dart';

void main() {
  const kgPlates = AppSettings.defaultKgPlates; // 25..1.25, 4 pairs each

  PlateResult calc(
    double target, {
    double bar = 20,
    List<PlateStock>? plates,
  }) =>
      calculatePlates(targetKg: target, barKg: bar, plates: plates ?? kgPlates);

  test('exact loads use the fewest plates, heaviest first', () {
    final r = calc(100);
    expect(r.status, PlateStatus.exact);
    expect(r.below.perSideKg, [25, 15]);
    expect(r.below.totalKg, 100);

    expect(calc(142.5).below.perSideKg, [25, 25, 10, 1.25]);
    expect(calc(22.5).below.perSideKg, [1.25]);
  });

  test('the bar alone is exact with no plates', () {
    final r = calc(20);
    expect(r.status, PlateStatus.exact);
    expect(r.below.perSideKg, isEmpty);
  });

  test('lighter than the bar', () {
    final r = calc(15);
    expect(r.status, PlateStatus.belowBar);
    expect(r.below.totalKg, 20);
  });

  test('impossible load gives the nearest below and above', () {
    final r = calc(101); // needs 40.5 per side
    expect(r.status, PlateStatus.approximate);
    expect(r.below.totalKg, 100);
    expect(r.above!.totalKg, 102.5);
  });

  test('more than you own: below is everything, no above', () {
    final r = calc(500, plates: const [PlateStock(weightKg: 20, pairs: 2)]);
    expect(r.status, PlateStatus.approximate);
    expect(r.below.totalKg, 100);
    expect(r.below.perSideKg, [20, 20]);
    expect(r.above, isNull);
  });

  test('beats greedy when plate counts are limited', () {
    // Per side 20: greedy takes the 15 and gets stuck; 10 + 10 is exact.
    final r = calc(
      60,
      plates: const [
        PlateStock(weightKg: 15, pairs: 1),
        PlateStock(weightKg: 10, pairs: 2),
      ],
    );
    expect(r.status, PlateStatus.exact);
    expect(r.below.perSideKg, [10, 10]);
  });

  test('no plates at all', () {
    final r = calc(60, plates: const []);
    expect(r.status, PlateStatus.approximate);
    expect(r.below.totalKg, 20);
    expect(r.above, isNull);
  });

  test('lb plates add up exactly despite kg storage', () {
    final lbPlates = AppSettings.defaultLbPlates;
    final r = calculatePlates(
      targetKg: lbToKg(225),
      barKg: lbToKg(45),
      plates: lbPlates,
    );
    expect(r.status, PlateStatus.exact);
    expect(r.below.perSideKg.map(kgToLb).map((v) => v.round()), [45, 45]);
    expect(formatWeight(r.below.totalKg, WeightUnit.lb), '225');

    final r2 = calculatePlates(
      targetKg: lbToKg(135 + 2.5 * 2),
      barKg: lbToKg(45),
      plates: lbPlates,
    );
    expect(r2.status, PlateStatus.exact);
    expect(r2.below.perSideKg.map((kg) => formatWeight(kg, WeightUnit.lb)), [
      '45',
      '2.5',
    ]);
  });

  test('large inventories stay fast', () {
    final many = [
      for (final kg in <double>[25, 20, 15, 10, 5, 2.5, 1.25, 0.5])
        PlateStock(weightKg: kg, pairs: AppSettings.maxPairs),
    ];
    final sw = Stopwatch()..start();
    final r = calculatePlates(targetKg: 397.75, barKg: 20, plates: many);
    expect(sw.elapsedMilliseconds, lessThan(500));
    expect(r.status, PlateStatus.approximate);
    expect(r.below.totalKg, closeTo(397.5, 1e-9)); // 188.75 per side
    expect(r.above!.totalKg, closeTo(398, 1e-9));
  });
}
