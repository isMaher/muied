import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/db_encryption.dart';
import 'package:mouid/core/db/vault.dart';
import 'package:mouid/core/db/vault_keys.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:sqlite3/sqlite3.dart';

const _key = '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';
const _otherKey =
    'ffeeddccbbaa99887766554433221100ffeeddccbbaa99887766554433221100';

/// Writes a real plain database with the app schema and some rows.
Future<void> _plainDb(String path) async {
  final db = AppDatabase.forTesting(NativeDatabase(File(path)));
  await db
      .into(db.records)
      .insert(
        RecordsCompanion.insert(
          type: RecordType.visit,
          title: 'Clinic',
          date: DateTime(2026, 1, 2),
        ),
      );
  await db
      .into(db.records)
      .insert(
        RecordsCompanion.insert(
          type: RecordType.lab,
          title: 'CBC',
          date: DateTime(2026, 1, 3),
        ),
      );
  await db
      .into(db.appointments)
      .insert(
        AppointmentsCompanion.insert(
          title: 'Dentist',
          scheduledAt: DateTime(2026, 2, 1),
        ),
      );
  await db.close();
}

AppDatabase _openEncrypted(String path, String key) => AppDatabase.forTesting(
  NativeDatabase(File(path), setup: Vault.unlocker(key)),
);

void main() {
  late Directory dir;
  late String path;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mouid_enc');
    path = '${dir.path}/mouid.sqlite';
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('native library is SQLite3MultipleCiphers', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    expect(db.select('PRAGMA cipher'), isNotEmpty);
  });

  test('migrates a plain database once and keeps every row', () async {
    await _plainDb(path);
    expect(DbEncryption.isPlaintext(File(path)), isTrue);

    DbEncryption.prepare(path, _key);

    expect(DbEncryption.isPlaintext(File(path)), isFalse);
    expect(File(DbEncryption.backupPath(path)).existsSync(), isFalse);
    expect(File('$path.enc-tmp').existsSync(), isFalse);

    final db = _openEncrypted(path, _key);
    addTearDown(db.close);
    final titles = (await db.select(db.records).get())
        .map((r) => r.title)
        .toList();
    expect(titles, ['Clinic', 'CBC']);
    expect(await db.select(db.appointments).get(), hasLength(1));
    // Schema version survived, so drift runs no migration.
    expect(
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      ),
      db.schemaVersion,
    );

    // A second prepare is a no-op on an encrypted file.
    final bytes = File(path).readAsBytesSync();
    DbEncryption.prepare(path, _key);
    expect(File(path).readAsBytesSync(), bytes);
  });

  test('DB is unreadable without the key', () async {
    await _plainDb(path);
    DbEncryption.prepare(path, _key);

    final plain = sqlite3.open(path);
    addTearDown(plain.close);
    expect(
      () => plain.select('SELECT count(*) FROM records'),
      throwsA(isA<SqliteException>()),
    );

    final wrong = sqlite3.open(path);
    addTearDown(wrong.close);
    expect(
      () => DbEncryption.unlock(wrong, _otherKey),
      throwsA(isA<SqliteException>()),
    );

    // No plain text from the rows is on disk.
    final raw = String.fromCharCodes(File(path).readAsBytesSync());
    expect(raw.contains('Clinic'), isFalse);
    expect(raw.contains('SQLite format 3'), isFalse);
  });

  test('a new database is created encrypted', () async {
    final db = _openEncrypted(path, _key);
    await db
        .into(db.records)
        .insert(
          RecordsCompanion.insert(
            type: RecordType.visit,
            title: 'New',
            date: DateTime(2026),
          ),
        );
    await db.close();
    expect(DbEncryption.isPlaintext(File(path)), isFalse);
    final plain = sqlite3.open(path);
    addTearDown(plain.close);
    expect(
      () => plain.select('SELECT * FROM records'),
      throwsA(isA<SqliteException>()),
    );
  });

  test('failed migration rolls back to the original plain file', () async {
    await _plainDb(path);
    final before = File(path).readAsBytesSync();
    // A directory where the temp copy goes makes the copy fail.
    Directory('$path.enc-tmp').createSync();

    expect(() => DbEncryption.prepare(path, _key), throwsA(anything));

    expect(File(path).readAsBytesSync(), before);
    expect(File(DbEncryption.backupPath(path)).existsSync(), isFalse);
    Directory('$path.enc-tmp').deleteSync();

    // The next start migrates normally.
    DbEncryption.prepare(path, _key);
    final db = _openEncrypted(path, _key);
    addTearDown(db.close);
    expect(await db.select(db.records).get(), hasLength(2));
  });

  test('crash after the swap: leftover rollback copy is removed', () async {
    await _plainDb(path);
    File(path).copySync(DbEncryption.backupPath(path));
    DbEncryption.prepare(path, _key);
    // Simulate a crash before the backup delete.
    File(path).copySync('${dir.path}/enc');
    await _plainDb('${dir.path}/plain2');
    File('${dir.path}/plain2').copySync(DbEncryption.backupPath(path));

    DbEncryption.prepare(path, _key);

    expect(File(DbEncryption.backupPath(path)).existsSync(), isFalse);
    expect(
      File(path).readAsBytesSync(),
      File('${dir.path}/enc').readAsBytesSync(),
    );
  });

  test(
    'crash before the swap: the rollback copy is restored and migrated',
    () async {
      await _plainDb(path);
      File(path).renameSync(DbEncryption.backupPath(path));

      DbEncryption.prepare(path, _key);

      expect(File(DbEncryption.backupPath(path)).existsSync(), isFalse);
      final db = _openEncrypted(path, _key);
      addTearDown(db.close);
      expect(await db.select(db.records).get(), hasLength(2));
    },
  );

  test(
    'export: VACUUM INTO stays encrypted, decryptInPlace makes it plain',
    () async {
      await _plainDb(path);
      DbEncryption.prepare(path, _key);
      final out = '${dir.path}/export.db';

      final db = sqlite3.open(path);
      DbEncryption.unlock(db, _key);
      db.execute("VACUUM INTO '$out'");
      db.close();

      expect(DbEncryption.isPlaintext(File(out)), isFalse);
      DbEncryption.decryptInPlace(out, _key);
      expect(DbEncryption.isPlaintext(File(out)), isTrue);
      final plain = sqlite3.open(out);
      addTearDown(plain.close);
      expect(plain.select('SELECT count(*) AS c FROM records').first['c'], 2);
    },
  );

  group('keys', () {
    test('secret is created once and derives stable, distinct keys', () async {
      final store = MemoryVaultSecretStore();
      expect(await VaultKeys.load(store, create: false), isNull);
      final a = (await VaultKeys.load(store))!;
      final b = (await VaultKeys.load(store))!;
      expect(store.values, hasLength(1));
      expect(a.databaseKeyHex, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(a.databaseKeyHex, b.databaseKeyHex);
      final fa = await a.fileKey.extractBytes();
      expect(fa, hasLength(32));
      expect(await b.fileKey.extractBytes(), fa);
      expect(VaultKeys.fromSecret(List.filled(16, 0)), throwsArgumentError);
    });

    test(
      'lost secret: the unreadable DB is moved aside, not deleted',
      () async {
        await _plainDb(path);
        DbEncryption.prepare(path, _key);

        final keys = await Vault.loadKeysForTest(
          MemoryVaultSecretStore(),
          path,
        );

        expect(File(path).existsSync(), isFalse);
        final aside = dir.listSync().whereType<File>().where(
          (f) => f.path.contains('.unreadable-'),
        );
        expect(aside, hasLength(1));
        expect(keys.databaseKeyHex, isNot(_key));
      },
    );

    test('plain DB with no secret yet is kept for migration', () async {
      await _plainDb(path);
      await Vault.loadKeysForTest(MemoryVaultSecretStore(), path);
      expect(DbEncryption.isPlaintext(File(path)), isTrue);
    });
  });
}
