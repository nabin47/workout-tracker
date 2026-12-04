import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/data/database/app_database.dart';
import 'package:liftlog/data/seed/exercise_seed.dart';
import 'package:liftlog/domain/exercise/equipment.dart';
import 'package:liftlog/domain/exercise/exercise_type.dart';
import 'package:liftlog/domain/exercise/muscle_group.dart';

import '../helpers/test_database.dart';

void main() {
  group('seed asset', () {
    late Map<String, dynamic> data;
    late List<Map<String, dynamic>> exercises;

    setUpAll(() async {
      data = jsonDecode(await loadSeedFromDisk()) as Map<String, dynamic>;
      exercises = (data['exercises'] as List).cast<Map<String, dynamic>>();
    });

    test('version matches bundledExerciseSeedVersion', () {
      expect(data['version'], bundledExerciseSeedVersion);
    });

    test('has the full library with unique ids and names', () {
      expect(exercises.length, 876);
      expect(exercises.map((e) => e['id']).toSet().length, exercises.length);
      expect(
        exercises.map((e) => e['sourceId']).toSet().length,
        exercises.length,
      );
    });

    test('every enum value is one the app knows (no silent fallbacks)', () {
      final types = ExerciseType.values.map((t) => t.name).toSet();
      final equipment = Equipment.values.map((e) => e.name).toSet();
      final muscles = MuscleGroup.values.map((m) => m.name).toSet();
      for (final e in exercises) {
        expect(types, contains(e['type']), reason: e['name']);
        expect(equipment, contains(e['equipment']), reason: e['name']);
        expect(muscles, contains(e['primaryMuscle']), reason: e['name']);
        for (final m in e['secondaryMuscles'] as List) {
          expect(muscles, contains(m), reason: e['name']);
        }
        expect(e['secondaryMuscles'], isNot(contains(e['primaryMuscle'])));
      }
    });

    test('every image exists and is declared as an asset', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('assets/exercises/images/'));
      final withImage = exercises.where((e) => e['image'] != null).toList();
      expect(withImage.length, greaterThan(870));
      for (final e in withImage) {
        expect(
          File(e['image'] as String).existsSync(),
          isTrue,
          reason: e['image'],
        );
      }
    });

    test('ids are UUIDs', () {
      final uuid = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      );
      for (final e in exercises) {
        expect(uuid.hasMatch(e['id'] as String), isTrue);
      }
    });
  });

  group('ensureExercisesSeeded', () {
    late AppDatabase db;

    setUp(() => db = newTestDatabase());
    tearDown(() => db.close());

    test('imports the library on first run, quickly', () async {
      final sw = Stopwatch()..start();
      expect(await ensureExercisesSeeded(db, loadSeedFromDisk), isTrue);
      sw.stop();
      expect(await db.exercisesDao.countAll(), 876);
      expect(sw.elapsedMilliseconds, lessThan(3000));
    });

    test('second run does nothing and does not load the asset', () async {
      await ensureExercisesSeeded(db, loadSeedFromDisk);
      var loaded = false;
      final imported = await ensureExercisesSeeded(db, () async {
        loaded = true;
        return loadSeedFromDisk();
      });
      expect(imported, isFalse);
      expect(loaded, isFalse);
    });

    test('a newer seed updates library fields but keeps user data', () async {
      await ensureExercisesSeeded(db, loadSeedFromDisk);
      final first = (await db.select(db.exercises).get()).first;
      await db.exercisesDao.updateExercise(
        first.id,
        const ExercisesCompanion(
          archived: Value(true),
          notes: Value('my cue'),
          defaultRestSeconds: Value(90),
        ),
      );
      await db.exercisesDao.insertExercise(
        ExercisesCompanion.insert(
          name: 'My Custom Lift',
          type: ExerciseType.weightReps,
          equipment: Equipment.dumbbell,
          primaryMuscle: MuscleGroup.chest,
          isCustom: const Value(true),
        ),
      );

      // Pretend the bundled seed is newer than what the database has.
      await db.settingsDao.setValue(exerciseSeedVersionKey, '0');
      final json = (jsonDecode(await loadSeedFromDisk()) as Map)
        ..['exercises'][0]['name'] = 'Renamed In Seed';
      await ensureExercisesSeeded(db, () async => jsonEncode(json));

      final after = await db.exercisesDao.getById(first.id);
      expect(after!.name, 'Renamed In Seed');
      expect(after.archived, isTrue);
      expect(after.notes, 'my cue');
      expect(after.defaultRestSeconds, 90);
      expect(await db.exercisesDao.countAll(), 877);
    });

    test('timestamps are stored as UTC text', () async {
      await ensureExercisesSeeded(db, loadSeedFromDisk);
      final raw = await db
          .customSelect('SELECT created_at FROM exercises LIMIT 1')
          .getSingle();
      expect(raw.read<String>('created_at'), endsWith('Z'));
      final row = (await db.select(db.exercises).get()).first;
      expect(row.createdAt.isUtc, isTrue);
    });
  });
}
