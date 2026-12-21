import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/settings.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/db/vault.dart';
import 'package:mouid/core/db/vault_keys.dart';
import 'package:mouid/core/notifications/notification_service.dart';
import 'package:mouid/features/backup/backup_providers.dart';
import 'package:mouid/features/backup/backup_ui.dart';
import 'package:mouid/features/doctor_ai/ai_config.dart';
import 'package:mouid/features/more/more_page.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/harness.dart' show memoryDb, settle, testUi;
import '../more/l10n_harness.dart';

import 'package:mouid/features/reminders/reminder_notifications.dart';

class _Notifications implements NotificationService {
  int cancelAllCalls = 0;
  @override
  Future<void> cancelAll() async => cancelAllCalls++;
  @override
  Future<void> show(int id, String title, String body) async {}
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> init() async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime at, {
    String? payload,
    bool daily = false,
  }) async {}
  @override
  Future<bool> refreshTimezone() async => false;
  @override
  Future<NotificationResponse?> launchResponse() async => null;
  @override
  Future<List<PendingNotificationRequest>> pending() async => const [];
}

class _Secrets implements SecretStore {
  final values = <String, String>{'ai.apiKey': 'sk-test'};
  @override
  Future<void> delete(String key) async => values.remove(key);
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

void main() {
  test('delete all leaves no files, prefs, secrets or reminders', () async {
    final root = await Directory.systemTemp.createTemp('muied-wipe-');
    addTearDown(() => root.delete(recursive: true));
    final docs = Directory(p.join(root.path, 'docs'))..createSync();
    final cache = Directory(p.join(root.path, 'cache'))..createSync();
    final support = Directory(p.join(root.path, 'support'))..createSync();

    final db = AppDatabase.forTesting(
      NativeDatabase(File(p.join(docs.path, 'mouid.sqlite'))),
    );
    await db
        .into(db.profiles)
        .insert(ProfilesCompanion.insert(name: const Value('Salma')));
    Directory(p.join(docs.path, 'attachments')).createSync();
    File(p.join(docs.path, 'attachments', 'a.pdf')).writeAsStringSync('x');
    Directory(p.join(cache.path, 'share')).createSync();
    File(p.join(cache.path, 'share', 'mouid-summary.pdf'))
        .writeAsStringSync('pdf');
    File(p.join(support.path, 'other.bin')).writeAsStringSync('y');
    // A decrypted attachment left open by the viewer.
    Directory(p.join(cache.path, 'attachments-open', 'x1'))
        .createSync(recursive: true);
    File(p.join(cache.path, 'attachments-open', 'x1', 'lab.pdf'))
        .writeAsStringSync('plain');

    final vaultStore = MemoryVaultSecretStore();
    final oldKeys = await Vault.loadKeysForTest(
      vaultStore,
      p.join(docs.path, 'mouid.sqlite'),
    );
    Vault.cacheKeysForTest(oldKeys);

    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'lockEnabled': true,
      'locale': 'ar',
    });
    final notifications = _Notifications();
    final secrets = _Secrets();
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(notifications),
        secretStoreProvider.overrideWithValue(secrets),
        wipeFoldersProvider.overrideWithValue(
          () async => [docs, cache, support],
        ),
        wipeSecureProvider.overrideWithValue(
          () async => secrets.values.clear(),
        ),
        wipeVaultProvider.overrideWithValue(() => Vault.forget(vaultStore)),
      ],
    );
    addTearDown(c.dispose);
    expect((await c.read(settingsProvider.future)).onboarded, isTrue);

    await c.read(backupActionsProvider).deleteAll();

    for (final d in [docs, cache, support]) {
      expect(d.listSync(recursive: true), isEmpty, reason: d.path);
    }
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    expect(secrets.values, isEmpty);
    // The vault secret is gone and no old key stays cached, so the next
    // open makes a fresh key.
    expect(vaultStore.values, isEmpty);
    expect(Vault.hasCachedKeys, isFalse);
    final newKeys = await Vault.loadKeysForTest(
      vaultStore,
      p.join(docs.path, 'mouid.sqlite'),
    );
    expect(newKeys.databaseKeyHex, isNot(oldKeys.databaseKeyHex));
    expect(notifications.cancelAllCalls, 1);
    final s = await c.read(settingsProvider.future);
    expect(s.onboarded, isFalse); // router sends the user to onboarding
    expect(s.lockEnabled, isFalse);
  });

  test('typed confirmation accepts DELETE or حذف only', () {
    expect(isDeleteConfirmation('DELETE'), isTrue);
    expect(isDeleteConfirmation(' حذف '), isTrue);
    expect(isDeleteConfirmation('delete'), isFalse);
    expect(isDeleteConfirmation(''), isFalse);
  });

  for (final lang in ['en', 'ar']) {
    testUi('More shows the data rows and gates delete ($lang)', (tester) async {
      final db = memoryDb();
      addTearDown(db.close);
      await pumpL10nPage(tester, const MorePage(), db: db, lang: lang);
      final ar = lang == 'ar';
      await tester.scrollUntilVisible(
        find.byKey(const Key('deleteAllData')),
        200,
      );
      // Let the scroll come to rest so the tap is not eaten by it.
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text(ar ? 'نسخ احتياطي الآن' : 'Back up now'),
        findsOneWidget,
      );
      expect(
        find.text(ar ? 'استعادة من نسخة احتياطية' : 'Restore from backup'),
        findsOneWidget,
      );
      expect(
        find.text(ar ? 'حذف كل بياناتي' : 'Delete all my data'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('deleteAllData')));
      await settle(tester);
      TextButton button() => tester.widget<TextButton>(
        find.byKey(const Key('deleteConfirmButton')),
      );
      expect(button().onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('deleteConfirmField')),
        ar ? 'حذف' : 'DELETE',
      );
      await tester.pump();
      expect(button().onPressed, isNotNull);
      await tester.tap(find.text(ar ? 'إلغاء' : 'Cancel'));
      await settle(tester);
      expect(find.byKey(const Key('deleteConfirmField')), findsNothing);
    });
  }
}
