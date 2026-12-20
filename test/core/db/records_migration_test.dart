import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('v1 to v2 adds the nullable record detail columns', () async {
    final raw = sqlite3.openInMemory();
    raw.execute('''
      CREATE TABLE records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        date INTEGER NOT NULL,
        hospital TEXT NOT NULL DEFAULT '',
        doctor TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL DEFAULT (strftime('%s','now')),
        updated_at INTEGER NOT NULL DEFAULT (strftime('%s','now'))
      );
      -- The rest of the v1 schema: the v2 migration alters these tables too.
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
      INSERT INTO records (type, title, date) VALUES ('visit', 'Old', 1700000000);
      PRAGMA user_version = 1;
    ''');
    final db = AppDatabase.forTesting(NativeDatabase.opened(raw));
    final rows = await db.select(db.records).get();
    expect(rows.single.title, 'Old');
    expect(rows.single.specialty, isNull);
    expect(rows.single.diagnosis, isNull);
    await db.close();
  });
}
