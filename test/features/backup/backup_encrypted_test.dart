import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/db_encryption.dart';
import 'package:mouid/core/db/vault.dart';
import 'package:mouid/core/db/vault_keys.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/backup/backup_archive.dart';
import 'package:mouid/features/backup/backup_crypto.dart';
import 'package:mouid/features/backup/backup_service.dart';
import 'package:mouid/features/records/data/attachment_store.dart';
import 'package:path/path.dart' as p;

const pass = 'correct horse battery';

/// Backup round trip with the real SQLite3MultipleCiphers library and the
/// attachment cipher, as on a phone.
void main() {
  late Directory root;
  late BackupLocations loc;
  late VaultKeys keys;
  late List<int> fileKey;
  late BackupService service;
  AppDatabase? live;

  AppDatabase open() => live = AppDatabase.forTesting(
    NativeDatabase(loc.dbFile, setup: Vault.unlocker(keys.databaseKeyHex)),
  );

  Future<void> closeLive() async => live?.close();

  setUp(() async {
    root = await Directory.systemTemp.createTemp('muied-backup-enc-');
    loc = BackupLocations(
      documents: Directory(p.join(root.path, 'docs'))..createSync(),
      temp: Directory(p.join(root.path, 'tmp'))..createSync(),
    );
    keys = (await VaultKeys.load(MemoryVaultSecretStore()))!;
    fileKey = await keys.fileKey.extractBytes();
    service = BackupService(
      locations: () async => loc,
      keys: () async => keys,
      clock: () => DateTime(2026, 12, 20, 9),
    );
  });

  tearDown(() async {
    await closeLive();
    live = null;
    await root.delete(recursive: true);
  });

  final pdf = Uint8List.fromList(List.generate(5000, (i) => i % 251));
  final jpg = Uint8List.fromList([1, 2, 3, 4]);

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
    await loc.attachments.create();
    await File(p.join(loc.attachments.path, 'a1.pdf'))
        .writeAsBytes(await AttachmentCipher.encrypt(pdf, fileKey));
    await File(p.join(loc.attachments.path, 'b2.jpg'))
        .writeAsBytes(await AttachmentCipher.encrypt(jpg, fileKey));
  }

  Future<List<String>> titles(AppDatabase db) async =>
      (await db.select(db.records).get()).map((r) => r.title).toList();

  test('export holds plain copies; restore encrypts them again', () async {
    final db = open();
    await seed(db);
    expect(DbEncryption.isPlaintext(loc.dbFile), isFalse);

    final out = await service.export(db, pass);

    // Inside the passphrase layer the database and files are plain, so the
    // backup opens on another phone with another device key.
    final c = unpackBackup(await const BackupCrypto().decrypt(out.bytes, pass));
    final snap = File(p.join(root.path, 'snap.sqlite'))..writeAsBytesSync(c.db);
    expect(DbEncryption.isPlaintext(snap), isTrue);
    expect(c.attachments['a1.pdf'], pdf);
    expect(c.attachments['b2.jpg'], jpg);
    expect(loc.temp.listSync(), isEmpty);

    // Change the live data so the restore has something to undo.
    await db.delete(db.records).go();
    await File(p.join(loc.attachments.path, 'a1.pdf')).delete();

    final staged = await service.stage(
      out.bytes,
      pass,
      currentSchema: db.schemaVersion,
    );
    await service.apply(
      staged,
      closeDb: closeLive,
      openAndVerify: () async {
        await open().customSelect('SELECT COUNT(*) FROM records').get();
      },
    );

    expect(DbEncryption.isPlaintext(loc.dbFile), isFalse);
    expect(await titles(live!), ['Blood test']);
    for (final e in {'a1.pdf': pdf, 'b2.jpg': jpg}.entries) {
      final raw = File(p.join(loc.attachments.path, e.key)).readAsBytesSync();
      expect(AttachmentCipher.isEncrypted(raw), isTrue, reason: e.key);
      expect(await AttachmentCipher.decrypt(raw, fileKey), e.value);
    }
    expect(loc.documents.listSync().map((e) => p.basename(e.path)).toSet(), {
      BackupLocations.dbName,
      'attachments',
    });
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('a backup restores on a phone with another device key', () async {
    final db = open();
    await seed(db);
    final out = await service.export(db, pass);
    await closeLive();
    live = null;
    for (final f in loc.dbFiles) {
      if (f.existsSync()) f.deleteSync();
    }
    await loc.attachments.delete(recursive: true);

    keys = (await VaultKeys.load(MemoryVaultSecretStore()))!;
    fileKey = await keys.fileKey.extractBytes();
    final staged = await service.stage(
      out.bytes,
      pass,
      currentSchema: db.schemaVersion,
    );
    await service.apply(
      staged,
      closeDb: closeLive,
      openAndVerify: () async {
        await open().customSelect('SELECT COUNT(*) FROM records').get();
      },
    );

    expect(await titles(live!), ['Blood test']);
    final raw = File(p.join(loc.attachments.path, 'a1.pdf')).readAsBytesSync();
    expect(await AttachmentCipher.decrypt(raw, fileKey), pdf);
  }, timeout: const Timeout(Duration(seconds: 60)));
}
