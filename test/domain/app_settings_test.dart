import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/domain/settings/app_settings.dart';
import 'package:liftlog/domain/units.dart';

void main() {
  test('defaults are sensible', () {
    const s = AppSettings();
    expect(s.unit, WeightUnit.kg);
    expect(s.barWeightKg, 20);
    expect(s.defaultRestSeconds, 120);
    expect(s.plates.first.weightKg, 25);
  });

  test('toMap/fromMap round-trips', () {
    final s = const AppSettings().copyWith(
      unit: WeightUnit.lb,
      themeMode: AppThemeMode.dark,
      defaultRestSeconds: 90,
      barWeightKg: 15,
      plates: const [
        PlateStock(weightKg: 1.25, pairs: 2),
        PlateStock(weightKg: 20, pairs: 6),
      ],
      showRpe: false,
    );
    final back = AppSettings.fromMap(s.toMap());
    expect(back, s);
    expect(back.plates.first.weightKg, 20, reason: 'sorted heaviest first');
    expect(back.showRpe, isFalse);
    expect(back.withUnit(WeightUnit.kg).showRpe, isFalse);
  });

  test('fromMap survives missing and corrupt values', () {
    expect(AppSettings.fromMap({}), const AppSettings());
    final s = AppSettings.fromMap({
      AppSettings.kUnit: 'parsecs',
      AppSettings.kThemeMode: 'neon',
      AppSettings.kDefaultRest: 'soon',
      AppSettings.kBarWeight: '-3',
      AppSettings.kPlates: '{not json',
    });
    expect(s, const AppSettings());
  });

  test('fromMap clamps the rest time', () {
    expect(
      AppSettings.fromMap({AppSettings.kDefaultRest: '5'}).defaultRestSeconds,
      AppSettings.minRestSeconds,
    );
    expect(
      AppSettings.fromMap({AppSettings.kDefaultRest: '99999'})
          .defaultRestSeconds,
      AppSettings.maxRestSeconds,
    );
  });

  test('lb user with nothing stored gets lb defaults', () {
    final s = AppSettings.fromMap({AppSettings.kUnit: 'lb'});
    expect(formatWeight(s.barWeightKg, WeightUnit.lb), '45');
    expect(s.plates.map((p) => formatWeight(p.weightKg, WeightUnit.lb)), [
      '45',
      '35',
      '25',
      '10',
      '5',
      '2.5',
    ]);
  });

  group('withUnit', () {
    test('swaps untouched defaults to the new unit', () {
      final lb = const AppSettings().withUnit(WeightUnit.lb);
      expect(lb.unit, WeightUnit.lb);
      expect(lb.barWeightKg, closeTo(lbToKg(45), 1e-9));
      expect(lb.plates, AppSettings.defaultLbPlates);
      final kg = lb.withUnit(WeightUnit.kg);
      expect(kg, const AppSettings());
    });

    test('keeps customised bar and plates', () {
      final custom = const AppSettings().copyWith(
        barWeightKg: 15,
        plates: const [PlateStock(weightKg: 10, pairs: 2)],
      );
      final lb = custom.withUnit(WeightUnit.lb);
      expect(lb.barWeightKg, 15);
      expect(lb.plates, const [PlateStock(weightKg: 10, pairs: 2)]);
    });

    test('same unit is a no-op', () {
      const s = AppSettings();
      expect(identical(s.withUnit(WeightUnit.kg), s), isTrue);
    });
  });

  group('plate inventory edits', () {
    const s = AppSettings();

    test('adding a new size keeps heaviest-first order', () {
      final r = s.withPlateAdded(0.5, 2);
      expect(r.plates.last, const PlateStock(weightKg: 0.5, pairs: 2));
      final r2 = s.withPlateAdded(50, 1);
      expect(r2.plates.first.weightKg, 50);
    });

    test('adding an existing size merges the pairs', () {
      final r = s.withPlateAdded(20, 2);
      expect(r.plates.length, s.plates.length);
      expect(r.plates[1], const PlateStock(weightKg: 20, pairs: 6));
    });

    test('pairs are clamped to 1..maxPairs', () {
      expect(s.withPlatePairs(20, 0).plates[1].pairs, 1);
      expect(s.withPlatePairs(20, 999).plates[1].pairs, AppSettings.maxPairs);
      expect(s.withPlatePairs(7, 3), s, reason: 'unknown size is a no-op');
    });

    test('removing a size', () {
      final r = s.withoutPlate(1.25);
      expect(r.plates.map((p) => p.weightKg), isNot(contains(1.25)));
      expect(r.plates.length, s.plates.length - 1);
    });

    test('lb plates match despite float conversion', () {
      final lb = s.withUnit(WeightUnit.lb);
      final r = lb.withPlatePairs(lbToKg(45), 8);
      expect(r.plates.first.pairs, 8);
    });
  });
}
