import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';

import '../../generated_migrations/schema.dart';

/// Opens a database at every older schema snapshot in drift_schemas/ and
/// checks that the app's migration brings it to the current schema exactly.
/// Regenerate after a schema change:
///   dart run drift_dev schema dump lib/core/db/database.dart drift_schemas/
///   dart run drift_dev schema generate drift_schemas/ test/generated_migrations/
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('the newest snapshot is the current schema version', () {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    expect(GeneratedHelper.versions.last, db.schemaVersion);
  });

  for (final from in GeneratedHelper.versions) {
    test('v$from migrates to the current schema', () async {
      final schema = await verifier.schemaAt(from);
      final db = AppDatabase.forTesting(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, db.schemaVersion);
    });
  }
}
