import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:io';

import 'package:mouid/app/settings.dart';
import 'package:mouid/core/diagnostics/error_log.dart';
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

/// Available when the page opens; the passcode can be removed later.
class _ChangingLock implements LockService {
  bool available = true;
  int calls = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<bool> authenticate(String reason) async {
    calls++;
    return true;
  }
}

class _FakeErrorLog extends ErrorLog {
  _FakeErrorLog(this.result) : super(() async => Directory('unused'));
  final File? result;
  @override
  Future<File?> readyFile() async => result;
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

  testUi('lock stays reachable after the phone screen lock is removed',
      (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({'lockEnabled': true});
    await pumpL10nPage(tester, const SettingsPage(), db: db, overrides: [
      lockServiceProvider.overrideWithValue(_FakeLock(available: false))
    ]);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(SettingsPage)));
    expect(find.byKey(const Key('lockSwitch')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await settle(tester);
    expect(container.read(settingsProvider).value!.lockEnabled, isFalse);
  });

  testUi('lock is not turned on once the screen lock is gone',
      (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final lock = _ChangingLock();
    await pumpL10nPage(tester, const SettingsPage(),
        db: db, overrides: [lockServiceProvider.overrideWithValue(lock)]);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(SettingsPage)));
    lock.available = false;
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await settle(tester);
    expect(lock.calls, 0);
    expect(container.read(settingsProvider).value!.lockEnabled, isFalse);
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

  testUi('export error log shares the file', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final shared = <String>[];
    await pumpL10nPage(tester, const SettingsPage(), db: db, overrides: [
      errorLogProvider.overrideWithValue(_FakeErrorLog(File('/x/e.log'))),
      fileSharerProvider.overrideWithValue((p) async => shared.add(p)),
    ]);
    await tester.scrollUntilVisible(
        find.byKey(const Key('exportErrorLog')), 100);
    await tester.tap(find.byKey(const Key('exportErrorLog')));
    await settle(tester);
    expect(shared, ['/x/e.log']);
  });

  testUi('export error log says when there is nothing to share',
      (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final shared = <String>[];
    await pumpL10nPage(tester, const SettingsPage(), db: db, overrides: [
      errorLogProvider.overrideWithValue(_FakeErrorLog(null)),
      fileSharerProvider.overrideWithValue((p) async => shared.add(p)),
    ]);
    await tester.scrollUntilVisible(
        find.byKey(const Key('exportErrorLog')), 100);
    await tester.tap(find.byKey(const Key('exportErrorLog')));
    await settle(tester);
    expect(shared, isEmpty);
    expect(find.text('No errors recorded'), findsOneWidget);
  });

  Future<void> scrollToHijri(WidgetTester tester) async {
    await tester.scrollUntilVisible(find.byKey(const Key('hijriSwitch')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const Key('hijriSwitch')));
    await settle(tester);
  }

  bool hijriSwitchValue(WidgetTester tester) => tester
      .widget<Switch>(find.descendant(
          of: find.byKey(const Key('hijriSwitch')),
          matching: find.byType(Switch)))
      .value;

  testUi('Hijri switch is on by default in Arabic and persists off',
      (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const SettingsPage(), db: db, lang: 'ar');
    await scrollToHijri(tester);
    expect(find.text('عرض التاريخ الهجري'), findsOneWidget);
    expect(hijriSwitchValue(tester), isTrue);
    await tester.tap(find.byKey(const Key('hijriSwitch')));
    await settle(tester);
    expect(hijriSwitchValue(tester), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('showHijri'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testUi('Hijri switch is off by default in English and turns on',
      (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const SettingsPage(), db: db);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(SettingsPage)));
    await scrollToHijri(tester);
    expect(hijriSwitchValue(tester), isFalse);
    await tester.tap(find.byKey(const Key('hijriSwitch')));
    await settle(tester);
    expect(container.read(settingsProvider).value!.showHijri, isTrue);
    expect(hijriSwitchValue(tester), isTrue);
  });
}
