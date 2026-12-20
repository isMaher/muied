import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/common.dart' as raw;

import 'db_encryption.dart';
import 'vault_keys.dart';

/// Process-wide access to the vault keys and the encrypted database.
class Vault {
  Vault._();

  static const databaseName = 'mouid';

  static Future<VaultKeys>? _keys;

  /// The vault keys, loaded (or created on first run) once per process.
  /// A failed load (keystore error) is not cached, so the next call retries.
  static Future<VaultKeys> keys() => _keys ??= _loadShared();

  static Future<VaultKeys> _loadShared() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      return await _loadKeys(
        const KeystoreVaultSecretStore(),
        Future.value(databasePath(docs.path)),
      );
    } catch (_) {
      _keys = null;
      rethrow;
    }
  }

  /// Deletes the vault secret and drops the cached keys, so the next open
  /// makes a fresh key. Only for "Delete all my data", after the database
  /// and attachments are gone: anything still encrypted with the old key
  /// becomes unreadable.
  static Future<void> forget([
    VaultSecretStore store = const KeystoreVaultSecretStore(),
  ]) async {
    _keys = null;
    await store.clear();
  }

  /// Test seam: whether keys are cached for this process.
  @visibleForTesting
  static bool get hasCachedKeys => _keys != null;

  /// Test seam: caches [keys] as if [keys()] had loaded them.
  @visibleForTesting
  static void cacheKeysForTest(VaultKeys keys) => _keys = Future.value(keys);

  /// Path of the database file inside [documentsDir].
  static String databasePath(String documentsDir) =>
      p.join(documentsDir, '$databaseName.sqlite');

  /// Loads the keys. When no secret is stored but an encrypted database is
  /// on disk (keystore wiped, app data partly restored), the database can
  /// never be opened again: it is moved aside, not deleted, and a new secret
  /// is made so the app still starts.
  static Future<VaultKeys> _loadKeys(
    VaultSecretStore store,
    Future<String> dbPath,
  ) async {
    if (!await VaultKeys.hasSecret(store)) {
      final file = File(await dbPath);
      if (file.existsSync() &&
          file.lengthSync() > 0 &&
          !DbEncryption.isPlaintext(file)) {
        final aside =
            '${file.path}.unreadable-${DateTime.now().millisecondsSinceEpoch}';
        file.renameSync(aside);
      }
    }
    return (await VaultKeys.load(store))!;
  }

  /// Test seam: loads keys from [store] for a database at [dbPath].
  static Future<VaultKeys> loadKeysForTest(
    VaultSecretStore store,
    String dbPath,
  ) => _loadKeys(store, Future.value(dbPath));

  /// The encrypted app database connection. Migrates a plain database on
  /// first use.
  static DatabaseConnection openDatabase() => DatabaseConnection.delayed(
    Future(() async {
      final dir = await getApplicationDocumentsDirectory();
      final path = databasePath(dir.path);
      final keyHex = (await keys()).databaseKeyHex;
      DbEncryption.prepare(path, keyHex);
      return driftDatabase(
        name: databaseName,
        native: DriftNativeOptions(
          databasePath: () async => path,
          setup: unlocker(keyHex),
        ),
      );
    }),
  );

  /// Setup callback for drift's background isolate. Captures only the key
  /// string so it can be sent across isolates.
  static void Function(raw.CommonDatabase) unlocker(String keyHex) =>
      (db) => DbEncryption.unlock(db, keyHex);
}
