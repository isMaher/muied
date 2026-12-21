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

import '../../generated_migrations/schema_v1.dart';

const pass = 'correct horse battery';

/// The app's current schema version (AppDatabase.schemaVersion).
const schema = 5;

void main() {
  late Directory root;
  late BackupLocations loc;
  late BackupService service;
  AppDatabase? live;

  AppDatabase open() =>
      live = AppDatabase.forTesting(NativeDatabase(loc.dbFile));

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
    await db
        .into(db.profiles)
        .insert(
          ProfilesCompanion.insert(
            name: const Value('Salma'),
            allergies: const Value('Dust'),
          ),
        );
    final r = await db
        .into(db.records)
        .insert(
          RecordsCompanion.insert(
            type: RecordType.values.first,
            title: 'Blood test',
            date: DateTime(2026, 1, 2),
          ),
        );
    await db
        .into(db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            recordId: r,
            filePath: 'a1.pdf',
            originalName: const Value('lab.pdf'),
          ),
        );
    await db
        .into(db.medicines)
        .insert(
          MedicinesCompanion.insert(
            name: 'Metformin',
            timesOfDay: ['08:00', '20:00'],
            startDate: DateTime(2026, 1, 1),
            pillsLeft: const Value(23),
            pillsPerDose: const Value(2),
            refillAt: const Value(5),
          ),
        );
    await db
        .into(db.appointments)
        .insert(
          AppointmentsCompanion.insert(
            title: 'Clinic',
            scheduledAt: DateTime(2026, 2, 1, 10),
          ),
        );
    await loc.attachments.create();
    await File(p.join(loc.attachments.path, 'a1.pdf'))
        .writeAsBytes(List.generate(5000, (i) => i % 251));
    await File(p.join(loc.attachments.path, 'b2.jpg'))
        .writeAsBytes([1, 2, 3, 4]);
  }

  Future<Map<String, List<Map<String, Object?>>>> dump(AppDatabase db) async =>
      {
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
    final staged = await service.stage(
      bytes,
      passphrase,
      currentSchema: schema,
    );
    await service.apply(
      staged,
      closeDb: closeLive,
      openAndVerify: () async {
        await open().customSelect('SELECT COUNT(*) FROM records').get();
      },
    );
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
    // Refill tracking (schema v5) comes back too.
    final m = await live!.select(live!.medicines).getSingle();
    expect((m.pillsLeft, m.pillsPerDose, m.refillAt), (23, 2, 5));
    expect(await files(), beforeFiles);
    // No staging or rollback copies left behind.
    expect(loc.documents.listSync().map((e) => p.basename(e.path)).toSet(), {
      BackupLocations.dbName,
      'attachments',
    });
    expect(loc.temp.listSync(), isEmpty);
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('wrong passphrase is rejected and live data stays', () async {
    final db = open();
    await seed(db);
    final out = await service.export(db, pass);
    final before = await dump(db);

    await expectLater(
      service.stage(out.bytes, 'wrong passphrase', currentSchema: schema),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.wrongPassphrase,
        ),
      ),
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
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.corrupted,
        ),
      ),
    );

    final truncated = Uint8List.sublistView(
      out.bytes,
      0,
      out.bytes.length - 100,
    );
    await expectLater(
      service.stage(truncated, pass, currentSchema: schema),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.corrupted,
        ),
      ),
    );

    await expectLater(
      service.stage(
        Uint8List.fromList(List.filled(200, 7)),
        pass,
        currentSchema: schema,
      ),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.notABackup,
        ),
      ),
    );
    // Nothing staged on disk.
    expect(
      loc.documents.listSync().map((e) => p.basename(e.path)),
      isNot(contains(startsWith('.restore'))),
    );
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('backup from a newer schema is rejected', () async {
    final db = open();
    await seed(db);
    final out = await service.export(db, pass);
    await expectLater(
      service.stage(out.bytes, pass, currentSchema: schema - 1),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.newerSchema,
        ),
      ),
    );
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('v1 backup restores and migrates on open', () async {
    final v1 = File(p.join(root.path, 'v1.sqlite'));
    // The real v1 shape, from the drift_schemas snapshot.
    final old = DatabaseAtV1(NativeDatabase(v1));
    await old.customStatement(
      "INSERT INTO medicines (name, times_of_day, start_date) "
      "VALUES ('Old med', '[\"08:00\"]', 0)",
    );
    await old.close();
    final zip = packBackup(
      BackupContents(
        schemaVersion: 1,
        createdAt: DateTime(2025),
        db: await v1.readAsBytes(),
        attachments: {
          'x.pdf': Uint8List.fromList([5, 6]),
        },
      ),
    );
    final bytes = await const BackupCrypto().encrypt(zip, pass);

    await seed(open());
    await restore(bytes, pass);

    final m = await live!.select(live!.medicines).getSingle();
    expect(m.name, 'Old med');
    expect(m.remarks, isNull); // v2 column added by the migration
    expect(await files(), {
      'x.pdf': [5, 6],
    });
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
      service.apply(
        staged,
        closeDb: closeLive,
        openAndVerify: () async {
          open();
          if (calls++ == 0) throw StateError('boom');
        },
      ),
      throwsA(
        isA<BackupException>().having(
          (e) => e.error,
          'error',
          BackupError.restoreFailed,
        ),
      ),
    );
    expect(await dump(live!), before);
    expect(await files(), beforeFiles);
    expect(loc.documents.listSync().map((e) => p.basename(e.path)).toSet(), {
      BackupLocations.dbName,
      'attachments',
    });
  }, timeout: const Timeout(Duration(seconds: 60)));
}
