import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';

import '../../generated_migrations/schema.dart';

/// Data checks on top of schema_steps_test.dart: rows written at an old
/// schema version (from the drift_schemas/ snapshots) survive the upgrade.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  Future<AppDatabase> openAt(int version, String seed) async {
    final schema = await verifier.schemaAt(version);
    schema.rawDatabase.execute(seed);
    final db = AppDatabase.forTesting(schema.newConnection());
    addTearDown(db.close);
    return db;
  }

  test('v1 dedupes dose logs and adds the v2 columns as null', () async {
    final db = await openAt(1, '''
INSERT INTO records (type, title, date) VALUES ('visit', 'Old', 1700000000);
INSERT INTO medicines (name, times_of_day, start_date) VALUES ('m', '["08:00"]', 0);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 100, NULL);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 100, 150);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 200, NULL);
INSERT INTO appointments (title, scheduled_at) VALUES ('a', 5);
''');
    final logs = await db.select(db.doseLogs).get();
    expect(logs, hasLength(2));
    // v1 goes straight to the current dose_logs shape, skipped_at included.
    expect(logs.map((l) => l.skippedAt), everyElement(isNull));
    expect(
      logs
          .firstWhere(
            (l) => l.scheduledAt.millisecondsSinceEpoch ~/ 1000 == 100,
          )
          .takenAt,
      isNotNull,
    );
    final m = await db.select(db.medicines).getSingle();
    expect(m.recordId, isNull);
    expect(m.remarks, isNull);
    expect((await db.select(db.appointments).getSingle()).recordId, isNull);
    final r = await db.select(db.records).getSingle();
    expect(r.title, 'Old');
    expect(r.specialty, isNull);
    expect(r.diagnosis, isNull);
  });

  test('v2 adds skipped_at to dose logs and keeps the rows', () async {
    final db = await openAt(2, '''
INSERT INTO medicines (name, times_of_day, start_date) VALUES ('m', '["08:00"]', 0);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 100, 150);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 200, NULL);
''');
    final logs = await (db.select(
      db.doseLogs,
    )..orderBy([(d) => OrderingTerm.asc(d.scheduledAt)])).get();
    expect(logs, hasLength(2));
    expect(logs.first.takenAt, isNotNull);
    expect(logs.map((l) => l.skippedAt), everyElement(isNull));
    // The new column is writable.
    await (db.update(db.doseLogs)..where((d) => d.id.equals(logs.last.id)))
        .write(DoseLogsCompanion(skippedAt: Value(DateTime(2024, 6, 15))));
    final after = await (db.select(
      db.doseLogs,
    )..where((d) => d.id.equals(logs.last.id))).getSingle();
    expect(after.skippedAt, DateTime(2024, 6, 15));
  });

  test('v3 keeps medicines on a daily schedule', () async {
    final db = await openAt(3, '''
INSERT INTO medicines (name, times_of_day, start_date) VALUES ('m', '["08:00","20:00"]', 0);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 100, 150);
''');
    final m = await db.select(db.medicines).getSingle();
    expect(m.scheduleType, ScheduleType.daily);
    expect(m.timesOfDay, ['08:00', '20:00']);
    expect(m.intervalDays, isNull);
    expect(m.weekdays, isNull);
    expect(m.intervalHours, isNull);
    expect(m.hoursFrom, isNull);
    expect(m.hoursUntil, isNull);
    expect(await db.select(db.doseLogs).get(), hasLength(1));
  });

  test('v4 keeps medicines and dose logs, refill tracking off', () async {
    final db = await openAt(4, '''
INSERT INTO medicines (name, times_of_day, start_date, schedule_type, interval_days)
  VALUES ('Metformin', '["08:00"]', 0, 'everyNDays', 3);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 100, 150);
''');
    final m = await db.select(db.medicines).getSingle();
    expect(m.name, 'Metformin');
    expect(m.scheduleType, ScheduleType.everyNDays);
    expect(m.intervalDays, 3);
    expect(m.pillsLeft, isNull);
    expect(m.pillsPerDose, 1);
    expect(m.refillAt, 7);
    expect(await db.select(db.doseLogs).get(), hasLength(1));
  });
}
