import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/db/vault.dart';

/// Folders whose whole content belongs to the app and is removed on wipe.
/// On a phone: documents (database, attachments), cache (share PDFs,
/// picker copies, backup snapshots, decrypted attachments left open in
/// `attachments-open/`) and application support.
Future<List<Directory>> deviceWipeFolders() async => [
      await getApplicationDocumentsDirectory(),
      await getTemporaryDirectory(),
      await getApplicationSupportDirectory(),
    ];

/// Removes every piece of user data the app keeps on the device.
class DataWipe {
  DataWipe({
    required this.folders,
    required this.cancelNotifications,
    required this.closeDb,
    Future<void> Function()? clearPrefs,
    Future<void> Function()? clearSecure,
    Future<void> Function()? clearVault,
  })  : clearPrefs = clearPrefs ?? _clearPrefs,
        clearSecure = clearSecure ?? _clearSecure,
        clearVault = clearVault ?? Vault.forget;

  final Future<List<Directory>> Function() folders;
  final Future<void> Function() cancelNotifications;
  final Future<void> Function() closeDb;
  final Future<void> Function() clearPrefs;
  final Future<void> Function() clearSecure;

  /// Deletes the vault secret (its own keystore namespace) so the next
  /// open makes a fresh key.
  final Future<void> Function() clearVault;

  static Future<void> _clearPrefs() async =>
      (await SharedPreferences.getInstance()).clear();

  static Future<void> _clearSecure() => const FlutterSecureStorage().deleteAll();

  /// Runs every step even if one fails, then rethrows the first error.
  Future<void> run() async {
    Object? first;
    Future<void> step(Future<void> Function() f) async {
      try {
        await f();
      } catch (e) {
        first ??= e;
      }
    }

    await step(cancelNotifications);
    await step(closeDb);
    for (final dir in await folders()) {
      await step(() => _emptyFolder(dir));
    }
    await step(clearPrefs);
    await step(clearSecure);
    await step(clearVault);
    if (first != null) throw first!;
  }

  static Future<void> _emptyFolder(Directory dir) async {
    if (!await dir.exists()) return;
    for (final e in await dir.list(followLinks: false).toList()) {
      await e.delete(recursive: true);
    }
  }
}
