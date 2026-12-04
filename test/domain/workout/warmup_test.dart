import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/domain/settings/app_settings.dart';
import 'package:liftlog/domain/workout/plates.dart';
import 'package:liftlog/domain/workout/warmup.dart';

double loadable(double target) => calculatePlates(
  targetKg: target,
  barKg: 20,
  plates: AppSettings.defaultKgPlates,
).below.totalKg;

void main() {
  test('barbell ramp: bar × 10, then 40/60/80% rounded to plates', () {
    expect(warmupSets(workingKg: 100, startKg: 20, roundDown: loadable), const [
      WarmupSet(20, 10),
      WarmupSet(40, 5),
      WarmupSet(60, 3),
      WarmupSet(80, 2),
    ]);
    // 140: 56 → 55, 84 → 82.5, 112 → 110 (rounded down to loadable).
    expect(warmupSets(workingKg: 140, startKg: 20, roundDown: loadable), const [
      WarmupSet(20, 10),
      WarmupSet(55, 5),
      WarmupSet(82.5, 3),
      WarmupSet(110, 2),
    ]);
  });

  test('light working weights skip steps that round to the bar', () {
    // 40 × 0.4 = 16 and 40 × 0.6 = 24 → 22.5; 40 × 0.8 = 32 → 30.
    expect(warmupSets(workingKg: 40, startKg: 20, roundDown: loadable), const [
      WarmupSet(20, 10),
      WarmupSet(22.5, 3),
      WarmupSet(30, 2),
    ]);
  });

  test('working weight at or below the bar needs no warm-up', () {
    expect(
      warmupSets(workingKg: 20, startKg: 20, roundDown: loadable),
      isEmpty,
    );
    expect(warmupSets(workingKg: 0, startKg: 20, roundDown: loadable), isEmpty);
  });

  test('dumbbells: no bar set, rounded to 2.5 kg', () {
    expect(
      warmupSets(
        workingKg: 30,
        startKg: 0,
        roundDown: (kg) => roundDownTo(kg, 2.5),
      ),
      // 12 → 10, 18 → 17.5, 24 → 22.5 (always rounded down).
      const [WarmupSet(10, 5), WarmupSet(17.5, 3), WarmupSet(22.5, 2)],
    );
  });

  test('duplicate loads collapse', () {
    final sets = warmupSets(
      workingKg: 10,
      startKg: 0,
      roundDown: (kg) => roundDownTo(kg, 5),
    );
    // 4 → 0 (skipped), 6 → 5, 8 → 5 (duplicate, skipped).
    expect(sets, const [WarmupSet(5, 3)]);
  });

  test('roundDownTo', () {
    expect(roundDownTo(7.4999999999, 2.5), 7.5);
    expect(roundDownTo(7.4, 2.5), 5);
    expect(roundDownTo(13, 0), 13);
  });
}
