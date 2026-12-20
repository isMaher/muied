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
