import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:liftlog/data/database/app_database.dart';
import 'package:liftlog/data/seed/exercise_seed.dart';

AppDatabase newTestDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

/// Reads the real seed asset from disk (tests run from the package root).
Future<String> loadSeedFromDisk() => File(exerciseSeedAsset).readAsString();
