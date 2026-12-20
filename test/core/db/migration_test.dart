import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';

void main() {
  test(
    'v1 to v2 dedupes dose logs and adds recordId/remarks columns',
    () async {
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute('''
CREATE TABLE records (id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT NOT NULL,
  title TEXT NOT NULL, date INTEGER NOT NULL, hospital TEXT NOT NULL DEFAULT '',
  doctor TEXT NOT NULL DEFAULT '', notes TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL DEFAULT (strftime('%s','now')),
  updated_at INTEGER NOT NULL DEFAULT (strftime('%s','now')));
CREATE TABLE medicines (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
  dose TEXT NOT NULL DEFAULT '', form TEXT NOT NULL DEFAULT '',
  times_of_day TEXT NOT NULL, start_date INTEGER NOT NULL, end_date INTEGER,
  notes TEXT NOT NULL DEFAULT '', active INTEGER NOT NULL DEFAULT 1);
CREATE TABLE dose_logs (id INTEGER PRIMARY KEY AUTOINCREMENT,
  medicine_id INTEGER NOT NULL REFERENCES medicines(id) ON DELETE CASCADE,
  scheduled_at INTEGER NOT NULL, taken_at INTEGER);
CREATE TABLE appointments (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL,
  scheduled_at INTEGER NOT NULL, hospital TEXT NOT NULL DEFAULT '',
  doctor TEXT NOT NULL DEFAULT '', notes TEXT NOT NULL DEFAULT '',
  remind_before_minutes INTEGER NOT NULL DEFAULT 60);
INSERT INTO medicines (name, times_of_day, start_date) VALUES ('m', '["08:00"]', 0);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 100, NULL);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 100, 150);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 200, NULL);
INSERT INTO appointments (title, scheduled_at) VALUES ('a', 5);
PRAGMA user_version = 1;
''');
          },
        ),
      );
      addTearDown(db.close);
      final logs = await db.select(db.doseLogs).get();
      expect(logs, hasLength(2));
      // v1 goes straight to the current shape, skipped_at included.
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
    },
  );

  test('v2 to v3 adds skipped_at to dose logs and keeps the rows', () async {
    final db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
CREATE TABLE medicines (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
  dose TEXT NOT NULL DEFAULT '', form TEXT NOT NULL DEFAULT '',
  times_of_day TEXT NOT NULL, start_date INTEGER NOT NULL, end_date INTEGER,
  notes TEXT NOT NULL DEFAULT '', remarks TEXT, record_id INTEGER,
  active INTEGER NOT NULL DEFAULT 1);
CREATE TABLE dose_logs (id INTEGER PRIMARY KEY AUTOINCREMENT,
  medicine_id INTEGER NOT NULL REFERENCES medicines(id) ON DELETE CASCADE,
  scheduled_at INTEGER NOT NULL, taken_at INTEGER,
  UNIQUE (medicine_id, scheduled_at));
INSERT INTO medicines (name, times_of_day, start_date) VALUES ('m', '["08:00"]', 0);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 100, 150);
INSERT INTO dose_logs (medicine_id, scheduled_at, taken_at) VALUES (1, 200, NULL);
PRAGMA user_version = 2;
''');
        },
      ),
    );
    addTearDown(db.close);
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
}
