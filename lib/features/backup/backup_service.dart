import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import '../../core/db/database.dart';
import 'backup_archive.dart';
import 'backup_crypto.dart';

/// Where the app keeps its data. drift_flutter stores the database as
/// `<documents>/mouid.sqlite`; attachments live in `<documents>/attachments`.
class BackupLocations {
  const BackupLocations({required this.documents, required this.temp});
  final Directory documents;
  final Directory temp;

  static const dbName = 'mouid.sqlite';

  File get dbFile => File(p.join(documents.path, dbName));
  Directory get attachments => Directory(p.join(documents.path, 'attachments'));

  /// The database file plus its SQLite side files.
  List<File> get dbFiles => [
        for (final s in const ['', '-wal', '-shm', '-journal'])
          File('${dbFile.path}$s'),
      ];
}

Future<BackupLocations> deviceBackupLocations() async => BackupLocations(
      documents: await getApplicationDocumentsDirectory(),
      temp: await getTemporaryDirectory(),
    );

/// A decrypted, checked backup unpacked on disk, ready to swap in.
class StagedRestore {
  const StagedRestore(this.dir, this.contents);
  final Directory dir;
  final BackupContents contents;
  File get dbFile => File(p.join(dir.path, BackupLocations.dbName));
  Directory get attachments => Directory(p.join(dir.path, 'attachments'));
}

String backupFileName(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'muied-backup-${d.year}-${two(d.month)}-${two(d.day)}.muied';
}

const _tables = [
  'profiles',
  'records',
  'attachments',
  'medicines',
  'dose_logs',
  'appointments',
];

class BackupService {
  BackupService({
    required this.locations,
    this.crypto = const BackupCrypto(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Future<BackupLocations> Function() locations;
  final BackupCrypto crypto;
  final DateTime Function() _clock;

  /// Builds an encrypted backup of [db] and the attachments folder.
  Future<({String fileName, Uint8List bytes})> export(
      AppDatabase db, String passphrase) async {
    final loc = await locations();
    final now = _clock();
    await loc.temp.create(recursive: true);
    final snap = File(p.join(
        loc.temp.path, 'snapshot-${now.microsecondsSinceEpoch}.sqlite'));
    Uint8List dbBytes;
    try {
      if (await snap.exists()) await snap.delete();
      // Consistent copy while the database stays open.
      await db.customStatement('VACUUM INTO ?', [snap.path]);
      dbBytes = await snap.readAsBytes();
    } finally {
      if (await snap.exists()) await snap.delete();
    }

    final counts = <String, int>{};
    for (final t in _tables) {
      final row = await db.customSelect('SELECT COUNT(*) AS c FROM $t').getSingle();
      counts[t] = row.read<int>('c');
    }

    final files = <String, Uint8List>{};
    if (await loc.attachments.exists()) {
      await for (final e in loc.attachments.list(followLinks: false)) {
        if (e is File) files[p.basename(e.path)] = await e.readAsBytes();
      }
    }

    final zip = packBackup(BackupContents(
      schemaVersion: db.schemaVersion,
      createdAt: now,
      db: dbBytes,
      attachments: files,
      counts: counts,
    ));
    return (
      fileName: backupFileName(now),
      bytes: await crypto.encrypt(zip, passphrase),
    );
  }

  /// Decrypts, checks and unpacks [data] next to the live data.
  /// Nothing live is touched. Throws [BackupException].
  Future<StagedRestore> stage(
    Uint8List data,
    String passphrase, {
    required int currentSchema,
  }) async {
    final zip = await crypto.decrypt(data, passphrase);
    final c = unpackBackup(zip);
    if (c.schemaVersion > currentSchema) {
      throw const BackupException(BackupError.newerSchema);
    }
    if (c.schemaVersion < 1) {
      throw const BackupException(BackupError.corrupted, 'schema');
    }

    final loc = await locations();
    final dir = Directory(p.join(loc.documents.path,
        '.restore-${_clock().microsecondsSinceEpoch}'));
    await dir.create(recursive: true);
    final staged = StagedRestore(dir, c);
    try {
      await staged.dbFile.writeAsBytes(c.db, flush: true);
      _checkSqlite(staged.dbFile.path, c.schemaVersion);
      await staged.attachments.create();
      for (final e in c.attachments.entries) {
        await File(p.join(staged.attachments.path, e.key))
            .writeAsBytes(e.value, flush: true);
      }
    } catch (_) {
      await dir.delete(recursive: true);
      rethrow;
    }
    return staged;
  }

  void _checkSqlite(String path, int expectedVersion) {
    sql.Database? raw;
    try {
      raw = sql.sqlite3.open(path, mode: sql.OpenMode.readOnly);
      final ok = raw.select('PRAGMA integrity_check').first.values.first;
      final version = raw.select('PRAGMA user_version').first.values.first;
      if (ok != 'ok' || version != expectedVersion) {
        throw const BackupException(BackupError.corrupted, 'sqlite');
      }
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException(BackupError.corrupted, 'sqlite');
    } finally {
      raw?.close();
    }
  }

  /// Swaps [staged] in place of the live data. The old files are kept
  /// until [openAndVerify] succeeds on the new database; on any failure
  /// they are put back and [BackupError.restoreFailed] is thrown.
  Future<void> apply(
    StagedRestore staged, {
    required Future<void> Function() closeDb,
    required Future<void> Function() openAndVerify,
  }) async {
    final loc = await locations();
    final old = Directory(p.join(
        loc.documents.path, '.restore-old-${_clock().microsecondsSinceEpoch}'));
    await old.create(recursive: true);
    await closeDb();

    Future<void> moveLiveTo(Directory dest) async {
      for (final f in loc.dbFiles) {
        if (await f.exists()) {
          await f.rename(p.join(dest.path, p.basename(f.path)));
        }
      }
      if (await loc.attachments.exists()) {
        await loc.attachments.rename(p.join(dest.path, 'attachments'));
      }
    }

    Future<void> moveBackFrom(Directory src) async {
      for (final f in loc.dbFiles) {
        final saved = File(p.join(src.path, p.basename(f.path)));
        if (await saved.exists()) await saved.rename(f.path);
      }
      final savedAtt = Directory(p.join(src.path, 'attachments'));
      if (await savedAtt.exists()) await savedAtt.rename(loc.attachments.path);
    }

    await moveLiveTo(old);
    try {
      await staged.dbFile.rename(loc.dbFile.path);
      await staged.attachments.rename(loc.attachments.path);
      await openAndVerify();
    } catch (e) {
      try {
        await closeDb();
      } catch (_) {}
      final failed = Directory('${old.path}-failed');
      await failed.create();
      await moveLiveTo(failed);
      await moveBackFrom(old);
      await failed.delete(recursive: true);
      await old.delete(recursive: true);
      if (await staged.dir.exists()) await staged.dir.delete(recursive: true);
      try {
        await openAndVerify();
      } catch (_) {}
      throw BackupException(BackupError.restoreFailed, '$e');
    }
    await old.delete(recursive: true);
    if (await staged.dir.exists()) await staged.dir.delete(recursive: true);
  }
}
