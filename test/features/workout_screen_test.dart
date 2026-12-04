import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/data/repositories/settings_repository.dart';
import 'package:liftlog/data/repositories/workout_repository.dart';
import 'package:liftlog/domain/settings/app_settings.dart';
import 'package:liftlog/features/workout/set_row.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

const bench = 'Barbell Bench Press - Medium Grip';
const squat = 'Barbell Squat';

/// The n-th value field on screen (weight, reps, ...).
Finder field(int n) => find
    .descendant(of: find.byType(SetInputCell), matching: find.byType(TextField))
    .at(n);

Future<void> startWorkout(WidgetTester tester) async {
  await tester.tap(find.text('Start empty workout'));
  await tester.pumpAndSettle();
}

Future<void> addExercise(WidgetTester tester, List<String> names) async {
  await tester.tap(find.text('Add exercises'));
  await tester.pumpAndSettle();
  for (final name in names) {
    await tester.enterText(find.byType(TextField).first, name);
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.textContaining('Add ('));
  await tester.pumpAndSettle();
}

Future<void> logSet(
  WidgetTester tester, {
  required int fieldsBefore,
  String? kg,
  String? reps,
}) async {
  if (kg != null) await tester.enterText(field(fieldsBefore), kg);
  if (reps != null) await tester.enterText(field(fieldsBefore + 1), reps);
  await tester.pumpAndSettle();
}

Future<void> tapMenu(WidgetTester tester, String tooltip, String item) async {
  await tester.tap(find.byTooltip(tooltip).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadSeedOnce);

  testWidgets('log a set: values save, tick starts the rest timer', (
    tester,
  ) async {
    final alerts = FakeRestAlerts();
    final db = await pumpApp(tester, alerts: alerts);
    await startWorkout(tester);
    expect(alerts.prepared, 1, reason: 'asks for notification permission');
    await addExercise(tester, [bench]);

    expect(find.text(bench), findsOneWidget);
    expect(find.text('PREVIOUS'), findsOneWidget);
    expect(find.text('RPE'), findsWidgets);

    // Ticking without reps is refused.
    await tester.tap(find.byTooltip('Complete set 1'));
    await tester.pumpAndSettle();
    expect(find.text('Enter the reps first'), findsOneWidget);

    await logSet(tester, fieldsBefore: 0, kg: '100', reps: '5');
    await tester.tap(find.byTooltip('Complete set 1'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Untick set 1'), findsOneWidget);
    expect(find.text('500 kg'), findsOneWidget); // volume
    expect(find.text('Skip'), findsOneWidget); // rest timer
    expect(find.text('2:00'), findsOneWidget);
    expect(alerts.scheduled, hasLength(1));

    // Saved in the database already, before finishing.
    expect(await WorkoutRepository(db).activeId(), isNotNull);
    final s = await db.select(db.workoutSets).getSingle();
    expect(s.weightKg, 100);
    expect(s.reps, 5);
    expect(s.completedAt, isNotNull);

    // Rest timer controls.
    await tester.tap(find.text('+15s'));
    await tester.pumpAndSettle();
    expect(find.text('2:15'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Skip'), findsNothing);
    expect(alerts.cancels, greaterThan(0));
  });

  testWidgets('finish saves; next time shows previous and copies it', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await startWorkout(tester);
    await addExercise(tester, [bench]);
    await tester.tap(find.text('Add set'));
    await tester.pumpAndSettle();
    await logSet(tester, fieldsBefore: 0, kg: '100', reps: '5');
    await tester.tap(find.byTooltip('Complete set 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('Finish workout'), findsOneWidget);
    expect(
      find.textContaining('1 unticked set will be removed'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).first, 'Push day');
    await scrollAndTap(tester, find.text('Save workout'));
    await tester.pumpAndSettle();

    expect(find.text('Start empty workout'), findsOneWidget);
    expect(await WorkoutRepository(db).activeId(), isNull);
    final saved = await db.select(db.workouts).getSingle();
    expect(saved.name, 'Push day');
    expect(saved.endedAt, isNotNull);
    expect(await db.select(db.workoutSets).get(), hasLength(1));

    // Next workout: the previous column fills in, and ticking an empty
    // set copies last time's values.
    await startWorkout(tester);
    await addExercise(tester, [bench]);
    expect(find.text('100 × 5'), findsOneWidget);
    await tester.tap(find.byTooltip('Complete set 1'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Untick set 1'), findsOneWidget);
    expect(find.text('500 kg'), findsOneWidget);
  });

  testWidgets('a workout in progress comes back after the app restarts', (
    tester,
  ) async {
    // Build the "before the crash" state straight in the database.
    final db = await pumpApp(tester);
    final repo = WorkoutRepository(db);
    final id = await repo.startEmpty();
    final squatId = (await db.select(db.exercises).get())
        .firstWhere((e) => e.name == squat)
        .id;
    await repo.addExercises(id, [squatId]);
    final setId = (await db.select(db.workoutSets).getSingle()).id;
    await repo.setWeight(setId, 140);
    await repo.setReps(setId, 3);
    await tester.pumpAndSettle();

    // The Workout tab shows it with the values intact.
    expect(find.text(squat), findsOneWidget);
    expect(find.text('140'), findsOneWidget);
    expect(find.text('3'), findsWidgets);

    // On other tabs a banner leads back to it.
    await tapTab(tester, 'Exercises');
    expect(find.text('Workout in progress'), findsOneWidget);
    await tester.tap(find.text('Workout in progress'));
    await tester.pumpAndSettle();
    expect(find.text(squat), findsOneWidget);
  });

  testWidgets('discard asks first and soft-deletes', (tester) async {
    final db = await pumpApp(tester);
    await startWorkout(tester);
    await tapMenu(tester, 'Workout options', 'Discard workout');
    expect(find.text('Discard this workout?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Start empty workout'), findsOneWidget);
    final row = await db.select(db.workouts).getSingle();
    expect(row.deletedAt, isNotNull);
    expect(row.isActive, isFalse);
  });

  testWidgets('superset: rest only after the last exercise', (tester) async {
    final alerts = FakeRestAlerts();
    await pumpApp(tester, alerts: alerts);
    await startWorkout(tester);
    await addExercise(tester, [bench, squat]);

    await tapMenu(tester, 'Exercise options', 'Superset with…');
    await tester.tap(find.widgetWithText(CheckboxListTile, squat));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Group'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Superset ·'), findsNWidgets(2));

    // Bench (first in the superset): no rest.
    await logSet(tester, fieldsBefore: 0, kg: '60', reps: '10');
    await tester.tap(find.byTooltip('Complete set 1').first);
    await tester.pumpAndSettle();
    expect(alerts.scheduled, isEmpty);
    expect(find.text('Skip'), findsNothing);

    // Squat (last): rest starts.
    await logSet(tester, fieldsBefore: 2, kg: '80', reps: '8');
    await tester.tap(find.byTooltip('Complete set 1').last);
    await tester.pumpAndSettle();
    expect(alerts.scheduled, hasLength(1));
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets('plate calculator and warm-up sets', (tester) async {
    await pumpApp(tester);
    await startWorkout(tester);
    await addExercise(tester, [bench]);
    await logSet(tester, fieldsBefore: 0, kg: '100');

    await tapMenu(tester, 'Exercise options', 'Plate calculator');
    expect(find.text('Each side:'), findsOneWidget);
    expect(find.widgetWithText(Chip, '25'), findsOneWidget);
    expect(find.widgetWithText(Chip, '15'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10)); // close the sheet
    await tester.pumpAndSettle();

    await tapMenu(tester, 'Exercise options', 'Warm-up sets');
    expect(find.text('20 kg × 10'), findsOneWidget);
    expect(find.text('80 kg × 2'), findsOneWidget);
    await tester.tap(find.text('Add 4 warm-up sets'));
    await tester.pumpAndSettle();
    expect(find.text('W'), findsNWidgets(4));
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('inputs follow the exercise type and the RPE setting', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await SettingsRepository(db).save(const AppSettings(showRpe: false));
    await startWorkout(tester);
    await addExercise(tester, ['Plank']);
    expect(find.text('TIME'), findsOneWidget);
    expect(find.text('KG'), findsNothing);
    expect(find.text('RPE'), findsNothing);

    await tester.enterText(field(0), '1:30');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Complete set 1'));
    await tester.pumpAndSettle();
    final set = await db.select(db.workoutSets).getSingle();
    expect(set.durationS, 90);
    expect(set.completedAt, isNotNull);
  });

  testWidgets('remove asks when sets are done; set type menu', (tester) async {
    final db = await pumpApp(tester);
    await startWorkout(tester);
    await addExercise(tester, [bench]);
    await tester.tap(find.byTooltip('Set type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warm-up'));
    await tester.pumpAndSettle();
    expect(find.text('W'), findsOneWidget);

    await logSet(tester, fieldsBefore: 0, kg: '20', reps: '10');
    await tester.tap(find.byTooltip('Complete set W'));
    await tester.pumpAndSettle();
    await tapMenu(tester, 'Exercise options', 'Remove');
    expect(find.text('Remove $bench?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(find.text(bench), findsNothing);
    expect(await db.select(db.workoutExercises).get(), isEmpty);
  });
}
