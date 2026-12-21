import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../app/settings.dart';
import '../../core/db/providers.dart';
import '../../core/db/vault.dart';
import '../../core/db/vault_keys.dart';
import '../doctor_ai/ai_config.dart';
import '../doctor_ai/chat_controller.dart';
import '../records/data/attachment_store.dart';
import '../reminders/reminders_sync.dart';
import 'backup_service.dart';
import 'data_wipe.dart';
import '../reminders/reminder_notifications.dart';

/// Where data lives on disk; override in tests.
final backupLocationsProvider = Provider<Future<BackupLocations> Function()>(
  (ref) => deviceBackupLocations,
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    locations: ref.watch(backupLocationsProvider),
    keys: ref.watch(backupKeysProvider),
  ),
);

/// Shares the encrypted file the same way the PDF summary is shared.
final backupSharerProvider =
    Provider<Future<void> Function(Uint8List bytes, String name)>(
      (ref) =>
          (bytes, name) => Printing.sharePdf(bytes: bytes, filename: name),
    );

/// Lets the user pick a backup file; null when cancelled.
final backupFilePickerProvider = Provider<Future<Uint8List?> Function()>(
  (ref) => () async {
    final f = await FilePicker.pickFile();
    final path = f?.path;
    if (path == null) return null;
    try {
      return await File(path).readAsBytes();
    } finally {
      await FilePicker.clearTemporaryFiles();
    }
  },
);

/// Folders emptied by "Delete all my data"; override in tests.
final wipeFoldersProvider = Provider<Future<List<Directory>> Function()>(
  (ref) => deviceWipeFolders,
);

/// Secure storage and preferences clearing; override in tests.
final wipeSecureProvider = Provider<Future<void> Function()?>((ref) => null);

/// Vault secret clearing (`mouid_vault` namespace); override in tests.
final wipeVaultProvider = Provider<Future<void> Function()?>((ref) => null);

/// The vault keys used to decrypt for export and encrypt on restore;
/// override in tests.
final backupKeysProvider = Provider<Future<VaultKeys> Function()?>(
  (ref) => Vault.keys,
);

/// High-level backup actions that touch app state.
class BackupActions {
  BackupActions(this.ref);
  final Ref ref;

  Future<String> exportNow(String passphrase) async {
    final db = ref.read(appDatabaseProvider);
    final out = await ref.read(backupServiceProvider).export(db, passphrase);
    await ref.read(backupSharerProvider)(out.bytes, out.fileName);
    return out.fileName;
  }

  /// Restores [data]. Throws [BackupException] on a bad file or passphrase;
  /// in that case the current data stays untouched.
  Future<void> restore(Uint8List data, String passphrase) async {
    final service = ref.read(backupServiceProvider);
    final schema = ref.read(appDatabaseProvider).schemaVersion;
    final staged = await service.stage(data, passphrase, currentSchema: schema);
    await service.apply(
      staged,
      closeDb: () => ref.read(appDatabaseProvider).close(),
      openAndVerify: () async {
        ref.invalidate(appDatabaseProvider);
        final db = ref.read(appDatabaseProvider);
        // Opening runs drift migrations for an older backup.
        await db.customSelect('SELECT COUNT(*) FROM records').get();
      },
    );
    ref.invalidate(attachmentStoreProvider);
    await ref
        .read(remindersSyncProvider)
        .resyncAll(ref.read(reminderClockProvider)());
  }

  /// Deletes everything and resets state so the app starts at onboarding.
  Future<void> deleteAll() async {
    final secure = ref.read(wipeSecureProvider);
    final wipe = DataWipe(
      folders: ref.read(wipeFoldersProvider),
      cancelNotifications: () =>
          ref.read(notificationServiceProvider).cancelAll(),
      closeDb: () => ref.read(appDatabaseProvider).close(),
      clearSecure: secure,
      clearVault: ref.read(wipeVaultProvider),
    );
    try {
      await wipe.run();
    } finally {
      ref.invalidate(appDatabaseProvider);
      ref.invalidate(attachmentStoreProvider);
      ref.invalidate(aiConfigProvider);
      ref.invalidate(chatControllerProvider);
      ref.invalidate(settingsProvider);
    }
  }
}

final backupActionsProvider = Provider<BackupActions>(BackupActions.new);
