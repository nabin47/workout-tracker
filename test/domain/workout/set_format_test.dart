import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/domain/exercise/exercise_type.dart';
import 'package:liftlog/domain/units.dart';
import 'package:liftlog/domain/workout/set_format.dart';

void main() {
  test('formatDuration', () {
    expect(formatDuration(0), '0:00');
    expect(formatDuration(90), '1:30');
    expect(formatDuration(3723), '1:02:03');
    expect(formatDuration(-1), '0:00');
  });

  test('parseDurationInput', () {
    expect(parseDurationInput('90'), 90);
    expect(parseDurationInput('1:30'), 90);
    expect(parseDurationInput(' 1:02:03 '), 3723);
    expect(parseDurationInput('1:75'), isNull);
    expect(parseDurationInput('1::3'), isNull);
    expect(parseDurationInput('abc'), isNull);
    expect(parseDurationInput(''), isNull);
    expect(parseDurationInput('-5'), isNull);
  });

  test('parseRepsInput', () {
    expect(parseRepsInput('8'), 8);
    expect(parseRepsInput('8.5'), isNull);
    expect(parseRepsInput('-1'), isNull);
    expect(parseRepsInput(''), isNull);
  });

  test('distance units by exercise type', () {
    expect(distanceToMetres(ExerciseType.distanceDuration, 2.5), 2500);
    expect(distanceToMetres(ExerciseType.weightDistance, 40), 40);
    expect(distanceFromMetres(ExerciseType.distanceDuration, 2500), 2.5);
    expect(distanceSymbol(ExerciseType.weightDistance), 'm');
  });

  test('formatSetCompact per type', () {
    const kg = WeightUnit.kg;
    String f(ExerciseType t, SetValues v) => formatSetCompact(t, v, kg);
    expect(
      f(ExerciseType.weightReps, const SetValues(weightKg: 60, reps: 8)),
      '60 × 8',
    );
    expect(
      formatSetCompact(
        ExerciseType.weightReps,
        SetValues(weightKg: lbToKg(135), reps: 5),
        WeightUnit.lb,
      ),
      '135 × 5',
    );
    expect(
      f(
        ExerciseType.weightedBodyweight,
        const SetValues(weightKg: 20, reps: 8),
      ),
      '+20 × 8',
    );
    expect(
      f(
        ExerciseType.assistedBodyweight,
        const SetValues(weightKg: 15, reps: 6),
      ),
      '-15 × 6',
    );
    expect(f(ExerciseType.bodyweightReps, const SetValues(reps: 12)), '× 12');
    expect(f(ExerciseType.duration, const SetValues(durationS: 90)), '1:30');
    expect(
      f(
        ExerciseType.distanceDuration,
        const SetValues(distanceM: 2500, durationS: 720),
      ),
      '2.5 km · 12:00',
    );
    expect(
      f(
        ExerciseType.weightDistance,
        const SetValues(weightKg: 80, distanceM: 40),
      ),
      '80 × 40 m',
    );
  });
}
