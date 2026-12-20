import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/backup/backup_archive.dart';
import 'package:mouid/features/backup/backup_crypto.dart';
import 'package:mouid/features/backup/backup_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sql;

const pass = 'correct horse battery';

/// The app's current schema version (AppDatabase.schemaVersion).
const schema = 3;

void main() {
  late Directory root;
  late BackupLocations loc;
  late BackupService service;
  AppDatabase? live;

  AppDatabase open() => live = AppDatabase.forTesting(NativeDatabase(loc.dbFile));

  Future<void> closeLive() async => live?.close();

  setUp(() async {
    root = await Directory.systemTemp.createTemp('muied-backup-');
    loc = BackupLocations(
      documents: Directory(p.join(root.path, 'docs'))..createSync(),
      temp: Directory(p.join(root.path, 'tmp'))..createSync(),
    );
    service = BackupService(
      locations: () async => loc,
      clock: () => DateTime(2026, 12, 20, 9),
    );
  });

  tearDown(() async {
    await closeLive();
    live = null;
    await root.delete(recursive: true);
  });

  Future<void> seed(AppDatabase db) async {
    await db.into(db.profiles).insert(ProfilesCompanion.insert(
        name: const Value('Salma'), allergies: const Value('Dust')));
    final r = await db.into(db.records).insert(RecordsCompanion.insert(
        type: RecordType.values.first,
        title: 'Blood test',
        date: DateTime(2026, 1, 2)));
    await db.into(db.attachments).insert(AttachmentsCompanion.insert(
        recordId: r, filePath: 'a1.pdf', originalName: const Value('lab.pdf')));
    await db.into(db.medicines).insert(MedicinesCompanion.insert(
        name: 'Metformin', timesOfDay: ['08:00', '20:00'],
        startDate: DateTime(2026, 1, 1)));
    await db.into(db.appointments).insert(AppointmentsCompanion.insert(
        title: 'Clinic', scheduledAt: DateTime(2026, 2, 1, 10)));
    await loc.attachments.create();
    await File(p.join(loc.attachments.path, 'a1.pdf'))
        .writeAsBytes(List.generate(5000, (i) => i % 251));
    await File(p.join(loc.attachments.path, 'b2.jpg'))
        .writeAsBytes([1, 2, 3, 4]);
  }

  Future<Map<String, List<Map<String, Object?>>>> dump(AppDatabase db) async => {
        for (final t in [
          'profiles',
          'records',
          'attachments',
          'medicines',
          'dose_logs',
          'appointments',
        ])
          t: (await db.customSelect('SELECT * FROM $t ORDER BY 1').get())
              .map((r) => r.data)
              .toList(),
      };

  Future<Map<String, List<int>>> files() async => {
        if (await loc.attachments.exists())
          for (final f in loc.attachments.listSync().whereType<File>())
            p.basename(f.path): await f.readAsBytes(),
      };

  Future<void> restore(Uint8List bytes, String passphrase) async {
    final staged = await service.stage(bytes, passphrase, currentSchema: schema);
    await service.apply(staged, closeDb: closeLive, openAndVerify: () async {
      await open().customSelect('SELECT COUNT(*) FROM records').get();
    });
  }

  test('round trip restores equal rows and attachment bytes', () async {
    final db = open();
    await seed(db);
    final before = await dump(db);
    final beforeFiles = await files();

    final out = await service.export(db, pass);
    expect(out.fileName, 'muied-backup-2026-12-20.muied');
    expect(out.bytes.sublist(0, 8), BackupCrypto.magic);

    // Change the live data so the restore has something to undo.
    await db.delete(db.records).go();
    await db.delete(db.medicines).go();
    await File(p.join(loc.attachments.path, 'a1.pdf')).delete();
    await File(p.join(loc.attachments.path, 'new.png')).writeAsBytes([9]);

    await restore(out.bytes, pass);

    expect(await dump(live!), before);
    expect(await files(), beforeFiles);
    // No staging or rollback copies left behind.
    expect(
        loc.documents.listSync().map((e) => p.basename(e.path)).toSet(),
        {BackupLocations.dbName, 'attachments'});
    expect(loc.temp.listSync(), isEmpty);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('wrong passphrase is rejected and live data stays', () async {
    final db = open();
    await seed(db);
    final out = await service.export(db, pass);
    final before = await dump(db);

    await expectLater(
      service.stage(out.bytes, 'wrong passphrase', currentSchema: schema),
      throwsA(isA<BackupException>()
          .having((e) => e.error, 'error', BackupError.wrongPassphrase)),
    );
    expect(await dump(db), before);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('corrupted or foreign files are rejected', () async {
    final db = open();
    await seed(db);
    final out = await service.export(db, pass);

    final flipped = Uint8List.fromList(out.bytes);
    flipped[flipped.length - 40] ^= 0x01;
    await expectLater(
      service.stage(flipped, pass, currentSchema: schema),
      throwsA(isA<BackupException>()
          .having((e) => e.error, 'error', BackupError.corrupted)),
    );

    final truncated = Uint8List.sublistView(out.bytes, 0, out.bytes.length - 100);
    await expectLater(
      service.stage(truncated, pass, currentSchema: schema),
      throwsA(isA<BackupException>()
          .having((e) => e.error, 'error', BackupError.corrupted)),
    );

    await expectLater(
      service.stage(Uint8List.fromList(List.filled(200, 7)), pass,
          currentSchema: schema),
      throwsA(isA<BackupException>()
          .having((e) => e.error, 'error', BackupError.notABackup)),
    );
    // Nothing staged on disk.
    expect(loc.documents.listSync().map((e) => p.basename(e.path)),
        isNot(contains(startsWith('.restore'))));
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('backup from a newer schema is rejected', () async {
    final db = open();
    await seed(db);
    final out = await service.export(db, pass);
    await expectLater(
      service.stage(out.bytes, pass, currentSchema: schema - 1),
      throwsA(isA<BackupException>()
          .having((e) => e.error, 'error', BackupError.newerSchema)),
    );
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('v1 backup restores and migrates on open', () async {
    final v1 = File(p.join(root.path, 'v1.sqlite'));
    final raw = sql.sqlite3.open(v1.path);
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
CREATE TABLE profiles (id INTEGER NOT NULL DEFAULT 1 PRIMARY KEY,
  name TEXT NOT NULL DEFAULT '', birth_date INTEGER NULL,
  sex TEXT NOT NULL DEFAULT 'unspecified', blood_type TEXT NOT NULL DEFAULT 'unknown',
  height_cm REAL NULL, weight_kg REAL NULL, allergies TEXT NOT NULL DEFAULT '',
  chronic_conditions TEXT NOT NULL DEFAULT '',
  emergency_contact_name TEXT NOT NULL DEFAULT '',
  emergency_contact_phone TEXT NOT NULL DEFAULT '');
CREATE TABLE attachments (id INTEGER PRIMARY KEY AUTOINCREMENT,
  record_id INTEGER NOT NULL REFERENCES records(id) ON DELETE CASCADE,
  file_path TEXT NOT NULL, mime_type TEXT NOT NULL DEFAULT '',
  original_name TEXT NOT NULL DEFAULT '');
INSERT INTO medicines (name, times_of_day, start_date) VALUES ('Old med', '["08:00"]', 0);
PRAGMA user_version = 1;
''');
    raw.close();
    final zip = packBackup(BackupContents(
      schemaVersion: 1,
      createdAt: DateTime(2025),
      db: await v1.readAsBytes(),
      attachments: {'x.pdf': Uint8List.fromList([5, 6])},
    ));
    final bytes = await const BackupCrypto().encrypt(zip, pass);

    await seed(open());
    await restore(bytes, pass);

    final m = await live!.select(live!.medicines).getSingle();
    expect(m.name, 'Old med');
    expect(m.remarks, isNull); // v2 column added by the migration
    expect(await files(), {'x.pdf': [5, 6]});
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('failed open after swap puts the old data back', () async {
    final db = open();
    await seed(db);
    final out = await service.export(db, pass);
    await db.delete(db.medicines).go();
    final before = await dump(db);
    final beforeFiles = await files();

    final staged = await service.stage(out.bytes, pass, currentSchema: schema);
    var calls = 0;
    await expectLater(
      service.apply(staged, closeDb: closeLive, openAndVerify: () async {
        open();
        if (calls++ == 0) throw StateError('boom');
      }),
      throwsA(isA<BackupException>()
          .having((e) => e.error, 'error', BackupError.restoreFailed)),
    );
    expect(await dump(live!), before);
    expect(await files(), beforeFiles);
    expect(
        loc.documents.listSync().map((e) => p.basename(e.path)).toSet(),
        {BackupLocations.dbName, 'attachments'});
  }, timeout: const Timeout(Duration(seconds: 60)));
}
