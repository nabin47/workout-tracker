// Migration tests. When schemaVersion goes up, `dart run drift_dev
// make-migrations` exports the new schema and regenerates the helpers in
// generated/; every exported version must migrate to the latest and match.
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liftlog/data/database/app_database.dart';

import 'generated/schema.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('the app schema matches the latest exported schema', () async {
    final db = AppDatabase(DatabaseConnection(await verifier.startAt(1)));
    expect(
      db.schemaVersion,
      GeneratedHelper.versions.last,
      reason: 'Export the new schema: dart run drift_dev make-migrations',
    );
    await verifier.migrateAndValidate(db, db.schemaVersion);
    await db.close();
  });

  for (final from in GeneratedHelper.versions) {
    test('upgrades from v$from to the current version', () async {
      final connection = await verifier.startAt(from);
      final db = AppDatabase(DatabaseConnection(connection));
      await verifier.migrateAndValidate(db, db.schemaVersion);
      await db.close();
    });
  }
}
