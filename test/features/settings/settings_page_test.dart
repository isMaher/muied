import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/settings.dart';
import 'package:mouid/core/lock/lock_service.dart';
import 'package:mouid/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/harness.dart';
import '../more/l10n_harness.dart';

class _FakeLock implements LockService {
  _FakeLock({this.available = true, this.ok = true});
  final bool available, ok;
  int calls = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<bool> authenticate(String reason) async {
    calls++;
    return ok;
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testUi('lock toggle needs a successful authenticate', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final lock = _FakeLock(ok: false);
    await pumpL10nPage(tester, const SettingsPage(),
        db: db, overrides: [lockServiceProvider.overrideWithValue(lock)]);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(SettingsPage)));
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await settle(tester);
    expect(lock.calls, 1);
    expect(container.read(settingsProvider).value!.lockEnabled, isFalse);
  });

  testUi('lock toggle persists after authenticate', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final lock = _FakeLock();
    await pumpL10nPage(tester, const SettingsPage(),
        db: db, overrides: [lockServiceProvider.overrideWithValue(lock)]);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(SettingsPage)));
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await settle(tester);
    expect(container.read(settingsProvider).value!.lockEnabled, isTrue);
  });

  testUi('lock toggle is hidden when unavailable', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const SettingsPage(), db: db, overrides: [
      lockServiceProvider.overrideWithValue(_FakeLock(available: false))
    ]);
    expect(find.byKey(const Key('lockSwitch')), findsNothing);
  });

  testUi('language and theme rows persist', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const SettingsPage(), db: db);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(SettingsPage)));
    await tester.tap(find.byKey(const Key('theme-dark')));
    await settle(tester);
    expect(container.read(settingsProvider).value!.themeMode, ThemeMode.dark);
    await tester.tap(find.byKey(const Key('lang-ar')));
    await settle(tester);
    expect(container.read(settingsProvider).value!.locale, const Locale('ar'));
  });

  testUi('settings renders in ar at 360x690 without overflow', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const SettingsPage(), db: db, lang: 'ar');
    expect(find.text('اللغة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
