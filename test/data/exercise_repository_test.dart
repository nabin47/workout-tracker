import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/data/database/app_database.dart';
import 'package:liftlog/data/repositories/exercise_repository.dart';
import 'package:liftlog/data/seed/exercise_seed.dart';
import 'package:liftlog/domain/exercise/equipment.dart';
import 'package:liftlog/domain/exercise/exercise_draft.dart';
import 'package:liftlog/domain/exercise/exercise_type.dart';
import 'package:liftlog/domain/exercise/muscle_group.dart';

import '../helpers/test_database.dart';

const draft = ExerciseDraft(
  name: '  Landmine   Press ',
  type: ExerciseType.weightReps,
  equipment: Equipment.barbell,
  primaryMuscle: MuscleGroup.shoulders,
  secondaryMuscles: [MuscleGroup.triceps, MuscleGroup.shoulders],
  notes: ' one arm ',
);

void main() {
  late AppDatabase db;
  late ExerciseRepository repo;

  setUp(() {
    db = newTestDatabase();
    repo = ExerciseRepository(db);
  });
  tearDown(() => db.close());

  test('creates a custom exercise, normalised', () async {
    final id = await repo.createCustom(draft);
    final e = (await repo.getById(id))!;
    expect(e.name, 'Landmine Press');
    expect(e.isCustom, isTrue);
    expect(e.secondaryMuscles, [MuscleGroup.triceps]);
    expect(e.notes, 'one arm');
    expect(e.archived, isFalse);
  });

  test('custom exercise survives closing and reopening the database', () async {
    // Same as an app restart: write to a file, close it, open it again.
    final dir = await Directory.systemTemp.createTemp('liftlog_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/liftlog.sqlite');

    final first = AppDatabase(NativeDatabase(file));
    await ensureExercisesSeeded(first, loadSeedFromDisk);
    final id = await ExerciseRepository(first).createCustom(draft);
    await first.close();

    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);
    final e = await ExerciseRepository(reopened).getById(id);
    expect(e?.name, 'Landmine Press');
    expect(e?.isCustom, isTrue);
    expect(await reopened.exercisesDao.countAll(), 877);
    expect(
      await ensureExercisesSeeded(reopened, loadSeedFromDisk),
      isFalse,
      reason: 'the library is not re-imported on later launches',
    );
  });

  test('updates a custom exercise', () async {
    final id = await repo.createCustom(draft);
    await repo.updateCustom(
      id,
      const ExerciseDraft(
        name: 'Landmine Press (half kneeling)',
        type: ExerciseType.weightReps,
        equipment: Equipment.other,
        primaryMuscle: MuscleGroup.shoulders,
        notes: '',
      ),
    );
    final e = (await repo.getById(id))!;
    expect(e.name, 'Landmine Press (half kneeling)');
    expect(e.equipment, Equipment.other);
    expect(e.notes, isNull);
  });

  test('library exercises cannot be edited', () async {
    await ensureExercisesSeeded(db, loadSeedFromDisk);
    final seeded = (await repo.watchAll().first).first;
    expect(
      () => repo.updateCustom(seeded.id, draft),
      throwsA(isA<StateError>()),
    );
  });

  test('archive and restore', () async {
    final id = await repo.createCustom(draft);
    await repo.setArchived(id, true);
    expect((await repo.getById(id))!.archived, isTrue);
    await repo.setArchived(id, false);
    expect((await repo.getById(id))!.archived, isFalse);
  });

  test('watchById emits changes', () async {
    final id = await repo.createCustom(draft);
    final stream = repo.watchById(id);
    expectLater(stream.map((e) => e?.archived), emitsInOrder([false, true]));
    await Future<void>.delayed(Duration.zero);
    await repo.setArchived(id, true);
  });

  test('recently used: most recent first, deleted workouts ignored', () async {
    final a = await repo.createCustom(draft);
    final b = await repo.createCustom(
      const ExerciseDraft(
        name: 'B',
        type: ExerciseType.weightReps,
        equipment: Equipment.barbell,
        primaryMuscle: MuscleGroup.chest,
      ),
    );
    final c = await repo.createCustom(
      const ExerciseDraft(
        name: 'C',
        type: ExerciseType.weightReps,
        equipment: Equipment.barbell,
        primaryMuscle: MuscleGroup.chest,
      ),
    );

    Future<void> workout(
      String id,
      DateTime start,
      List<String> exerciseIds, {
      bool deleted = false,
    }) async {
      await db
          .into(db.workouts)
          .insert(
            WorkoutsCompanion.insert(
              id: Value(id),
              name: 'W',
              startedAt: start,
              deletedAt: Value(deleted ? DateTime.utc(2026, 12, 5) : null),
            ),
          );
      for (var i = 0; i < exerciseIds.length; i++) {
        await db
            .into(db.workoutExercises)
            .insert(
              WorkoutExercisesCompanion.insert(
                workoutId: id,
                exerciseId: exerciseIds[i],
                sortOrder: i,
              ),
            );
      }
    }

    await workout('w1', DateTime.utc(2026, 12, 1), [a, b]);
    await workout('w2', DateTime.utc(2026, 12, 3), [b]);
    await workout('w3', DateTime.utc(2026, 12, 4), [c], deleted: true);

    expect(await repo.watchRecentlyUsedIds().first, [b, a]);
  });
}
