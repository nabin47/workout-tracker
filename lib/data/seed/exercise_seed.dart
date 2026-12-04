import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/exercise/equipment.dart';
import '../../domain/exercise/exercise_type.dart';
import '../../domain/exercise/muscle_group.dart';
import '../database/app_database.dart';

/// Asset written by tool/build_exercise_seed.py.
const exerciseSeedAsset = 'assets/exercises/exercises.json';

/// Version of the bundled seed. Must match "version" in the asset (a test
/// checks this); bump both when the seed is regenerated with changes.
const bundledExerciseSeedVersion = 1;

/// Settings key holding the seed version already imported.
const exerciseSeedVersionKey = 'exercise_seed_version';

class ExerciseSeed {
  const ExerciseSeed(this.version, this.rows);

  final int version;
  final List<ExercisesCompanion> rows;

  factory ExerciseSeed.parse(String json) {
    final data = jsonDecode(json) as Map<String, dynamic>;
    final rows = [
      for (final e in (data['exercises'] as List).cast<Map<String, dynamic>>())
        ExercisesCompanion.insert(
          id: Value(e['id'] as String),
          sourceId: Value(e['sourceId'] as String),
          name: e['name'] as String,
          type: ExerciseType.fromName(e['type'] as String),
          equipment: Equipment.fromName(e['equipment'] as String),
          primaryMuscle: MuscleGroup.fromName(e['primaryMuscle'] as String),
          secondaryMuscles: Value([
            for (final m in (e['secondaryMuscles'] as List).cast<String>())
              MuscleGroup.fromName(m),
          ]),
          instructions: Value((e['instructions'] as List).cast<String>()),
          image: Value(e['image'] as String?),
          category: Value(e['category'] as String?),
        ),
    ];
    return ExerciseSeed(data['version'] as int, rows);
  }
}

/// Imports the bundled library if this database has an older seed version.
///
/// Seeded rows are upserted by their stable id. Only library fields are
/// overwritten; your notes, rest override and archive flag are kept, and
/// custom exercises are never touched. Returns true if it imported.
Future<bool> ensureExercisesSeeded(
  AppDatabase db,
  Future<String> Function() loadSeedJson,
) async {
  final stored = int.tryParse(
    await db.settingsDao.getValue(exerciseSeedVersionKey) ?? '',
  );
  // Most launches stop here without loading the 900 KB asset.
  if (stored != null && stored >= bundledExerciseSeedVersion) return false;
  final seed = ExerciseSeed.parse(await loadSeedJson());

  final now = DateTime.now().toUtc();
  await db.transaction(() async {
    await db.batch((b) {
      for (final row in seed.rows) {
        b.insert(
          db.exercises,
          row.copyWith(createdAt: Value(now), updatedAt: Value(now)),
          onConflict: DoUpdate(
            (_) => ExercisesCompanion(
              name: row.name,
              type: row.type,
              equipment: row.equipment,
              primaryMuscle: row.primaryMuscle,
              secondaryMuscles: row.secondaryMuscles,
              instructions: row.instructions,
              image: row.image,
              category: row.category,
              updatedAt: Value(now),
            ),
          ),
        );
      }
    });
    await db.settingsDao.setValue(exerciseSeedVersionKey, '${seed.version}');
  });
  return true;
}
