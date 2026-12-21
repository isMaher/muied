import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Minimal key-value seam over the platform keystore, so tests can use a map.
abstract class VaultSecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);

  /// Removes every value (used by "Delete all my data").
  Future<void> clear();
}

/// Keystore-backed store for the vault secret.
///
/// Android: AES-GCM values wrapped by an Android Keystore key, in their own
/// namespace, and never wiped on a read error (`resetOnError: false`), since
/// losing this secret makes the database unreadable.
/// iOS: Keychain, `first_unlock_this_device`, not synced to iCloud and not
/// restored to another device.
class KeystoreVaultSecretStore implements VaultSecretStore {
  const KeystoreVaultSecretStore();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      resetOnError: false,
      migrateWithBackup: true,
      storageNamespace: 'mouid_vault',
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
      synchronizable: false,
    ),
    mOptions: MacOsOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
      synchronizable: false,
    ),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  /// Deletes with the same options, so the `mouid_vault` namespace is the
  /// one cleared (a default `FlutterSecureStorage().deleteAll()` on Android
  /// does not reach it).
  @override
  Future<void> clear() => _storage.deleteAll();
}

/// In-memory store for tests.
class MemoryVaultSecretStore implements VaultSecretStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> clear() async => values.clear();
}

/// The two keys derived from one random 256-bit vault secret.
///
/// The secret is generated once and kept only in the keystore. The database
/// key and the attachment key are HKDF-SHA256 derivations with different
/// labels, so one keystore entry covers both and neither key is reused.
class VaultKeys {
  VaultKeys._(this.databaseKeyHex, this.fileKey);

  static const secretName = 'vault.secret.v1';

  /// Hex of the 32-byte SQLite3MultipleCiphers key (used with `PRAGMA hexkey`).
  final String databaseKeyHex;

  /// 32-byte AES-256-GCM key for attachment files.
  final SecretKey fileKey;

  /// Whether a secret already existed when [load] ran.
  static Future<bool> hasSecret(VaultSecretStore store) async =>
      (await store.read(secretName)) != null;

  /// Reads the vault secret, creating it when [create] is true and none is
  /// stored yet. Returns null when there is no secret and [create] is false.
  ///
  /// A keystore read error is rethrown: generating a new secret then would
  /// orphan the data encrypted with the old one.
  static Future<VaultKeys?> load(
    VaultSecretStore store, {
    bool create = true,
  }) async {
    var encoded = await store.read(secretName);
    if (encoded == null) {
      if (!create) return null;
      final rnd = Random.secure();
      final secret = Uint8List.fromList(
        List<int>.generate(32, (_) => rnd.nextInt(256)),
      );
      encoded = base64Encode(secret);
      await store.write(secretName, encoded);
      // Read back so a store that drops writes fails here, not after data
      // has been encrypted with a key nobody kept.
      if (await store.read(secretName) != encoded) {
        throw StateError('vault secret was not persisted');
      }
    }
    return fromSecret(base64Decode(encoded));
  }

  static Future<VaultKeys> fromSecret(List<int> secret) async {
    if (secret.length != 32) {
      throw ArgumentError.value(secret.length, 'secret', 'must be 32 bytes');
    }
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
    Future<List<int>> derive(String label) async => (await hkdf.deriveKey(
      secretKey: SecretKey(secret),
      nonce: utf8.encode('mouid-vault'),
      info: utf8.encode(label),
    )).extractBytes();
    final db = await derive('database/v1');
    final files = await derive('attachments/v1');
    return VaultKeys._(_hex(db), SecretKey(files));
  }

  static String _hex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
