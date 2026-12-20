import 'dart:io';
import 'dart:typed_data';

import 'package:sqlite3/common.dart' show CommonDatabase;
import 'package:sqlite3/sqlite3.dart';

/// Encryption at rest for the app database (SQLite3MultipleCiphers).
///
/// The native library is chosen in pubspec.yaml
/// (`hooks: user_defines: sqlite3: source: sqlite3mc`). The database is
/// opened with `PRAGMA hexkey` (raw 256-bit key, default cipher ChaCha20-
/// Poly1305), so every page on disk, the header included, is encrypted.
///
/// Export (backup branch): `VACUUM INTO 'out.db'` on the open connection
/// writes a copy encrypted with the same key, which is useless off the
/// device. To export, either `VACUUM INTO` a temp file and run
/// [decryptInPlace] on it, or `ATTACH 'tmp.db' AS plain KEY ''` and copy the
/// tables; then apply the export passphrase to that plain temp copy and
/// delete it. SQLite3MultipleCiphers has no `sqlcipher_export()`.
class DbEncryption {
  DbEncryption._();

  static final _plainHeader = Uint8List.fromList(
    'SQLite format 3\u0000'.codeUnits,
  );

  /// Statement that unlocks a connection with [keyHex].
  static String keyPragma(String keyHex) {
    _checkHex(keyHex);
    return "PRAGMA hexkey = '$keyHex'";
  }

  /// Unlocks [db] with [keyHex] and fails fast when the key is wrong or the
  /// native library has no encryption (for example a silent fallback to the
  /// system SQLite, which would otherwise write plain text).
  static void unlock(CommonDatabase db, String keyHex) {
    final cipher = db.select('PRAGMA cipher');
    if (cipher.isEmpty) {
      throw StateError('SQLite3MultipleCiphers is not loaded');
    }
    db.execute(keyPragma(keyHex));
    // Throws SQLITE_NOTADB when the key does not match.
    db.select('SELECT count(*) FROM sqlite_master');
  }

  /// True when [file] starts with the plain SQLite header.
  static bool isPlaintext(File file) {
    if (!file.existsSync() || file.lengthSync() < 16) return false;
    final raf = file.openSync();
    try {
      final head = raf.readSync(16);
      for (var i = 0; i < 16; i++) {
        if (head[i] != _plainHeader[i]) return false;
      }
      return true;
    } finally {
      raf.closeSync();
    }
  }

  /// Prepares the database file at [path] for an encrypted open with
  /// [keyHex]. Call before opening the database.
  ///
  /// - No file or an empty file: nothing to do (a new encrypted DB is made).
  /// - Plain file: one-time migration (see [_migrate]).
  /// - A rollback copy left by a crash mid-migration: finish or undo it.
  static void prepare(String path, String keyHex) {
    _checkHex(keyHex);
    final file = File(path);
    final backup = File(backupPath(path));
    final tmp = File('$path.enc-tmp');
    if (tmp.existsSync()) tmp.deleteSync();

    if (backup.existsSync()) {
      // A previous run stopped between the backup and its deletion.
      if (file.existsSync() && !isPlaintext(file) && _opensWith(path, keyHex)) {
        backup.deleteSync();
      } else {
        _deleteDb(path);
        backup.renameSync(path);
      }
    }

    if (file.existsSync() && file.lengthSync() == 0) file.deleteSync();
    if (isPlaintext(file)) _migrate(path, keyHex);
  }

  /// Path of the rollback copy kept while a migration runs.
  static String backupPath(String path) => '$path.plain-backup';

  /// Encrypts the plain database at [path] with [keyHex]:
  /// 1. copy it to a rollback file,
  /// 2. copy it to a temp file and encrypt that copy (`PRAGMA hexrekey`),
  /// 3. check that every table has the same row count and the schema
  ///    version is kept,
  /// 4. swap the temp file in, then delete the rollback copy.
  /// Any failure restores the original and rethrows.
  static void _migrate(String path, String keyHex) {
    final backup = File(backupPath(path));
    final tmpPath = '$path.enc-tmp';
    // Fold any WAL or hot journal into the main file first.
    final src = sqlite3.open(path);
    final Map<String, int> before;
    final int version;
    try {
      src.execute('PRAGMA wal_checkpoint(TRUNCATE)');
      src.execute('PRAGMA journal_mode = DELETE');
      before = _rowCounts(src);
      version = src.userVersion;
    } finally {
      src.close();
    }

    File(path).copySync(backup.path);
    try {
      File(path).copySync(tmpPath);
      final enc = sqlite3.open(tmpPath);
      try {
        enc.execute("PRAGMA hexrekey = '$keyHex'");
      } finally {
        enc.close();
      }
      if (isPlaintext(File(tmpPath))) {
        throw StateError('database was not encrypted');
      }
      final check = sqlite3.open(tmpPath);
      try {
        unlock(check, keyHex);
        final after = _rowCounts(check);
        if (check.userVersion != version || !_sameCounts(before, after)) {
          throw StateError('encrypted copy does not match: $before vs $after');
        }
      } finally {
        check.close();
      }
      _deleteDb(path);
      File(tmpPath).renameSync(path);
      backup.deleteSync();
    } catch (_) {
      final tmp = File(tmpPath);
      if (tmp.existsSync()) tmp.deleteSync();
      if (backup.existsSync()) {
        _deleteDb(path);
        backup.renameSync(path);
      }
      rethrow;
    }
  }

  /// Rewrites the encrypted database file at [path] as plain SQLite.
  /// For export copies only, never for the live database.
  static void decryptInPlace(String path, String keyHex) {
    final db = sqlite3.open(path);
    try {
      unlock(db, keyHex);
      db.execute("PRAGMA hexrekey = ''");
    } finally {
      db.close();
    }
  }

  static bool _opensWith(String path, String keyHex) {
    final db = sqlite3.open(path);
    try {
      unlock(db, keyHex);
      return true;
    } on Object {
      return false;
    } finally {
      db.close();
    }
  }

  static Map<String, int> _rowCounts(CommonDatabase db) {
    final tables = db
        .select(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%' ORDER BY name",
        )
        .map((r) => r['name'] as String);
    return {
      for (final t in tables)
        t:
            db
                    .select(
                      'SELECT count(*) AS c FROM "${t.replaceAll('"', '""')}"',
                    )
                    .first['c']
                as int,
    };
  }

  static bool _sameCounts(Map<String, int> a, Map<String, int> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  static void _deleteDb(String path) {
    for (final suffix in const ['', '-journal', '-wal', '-shm']) {
      final f = File('$path$suffix');
      if (f.existsSync()) f.deleteSync();
    }
  }

  static void _checkHex(String keyHex) {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(keyHex)) {
      throw ArgumentError('key must be 64 lowercase hex characters');
    }
  }
}
