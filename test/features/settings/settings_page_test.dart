import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dart:io';

import 'package:mouid/app/settings.dart';
import 'package:mouid/core/diagnostics/error_log.dart';
import 'package:mouid/core/lock/lock_service.dart';
import 'package:mouid/features/doctor_ai/ai_consent.dart';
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

/// Scrolls the settings list until [key] is fully on screen.
Future<void> show(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(f);
  await settle(tester);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testUi('lock toggle needs a successful authenticate', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final lock = _FakeLock(ok: false);
    await pumpL10nPage(
      tester,
      const SettingsPage(),
      db: db,
      overrides: [lockServiceProvider.overrideWithValue(lock)],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
    );
    await show(tester, 'lockSwitch');
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await settle(tester);
    expect(lock.calls, 1);
    expect(container.read(settingsProvider).value!.lockEnabled, isFalse);
  });

  testUi('lock toggle persists after authenticate', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final lock = _FakeLock();
    await pumpL10nPage(
      tester,
      const SettingsPage(),
      db: db,
      overrides: [lockServiceProvider.overrideWithValue(lock)],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
    );
    await show(tester, 'lockSwitch');
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await settle(tester);
    expect(container.read(settingsProvider).value!.lockEnabled, isTrue);
  });

  testUi('lock toggle is hidden when unavailable', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(
      tester,
      const SettingsPage(),
      db: db,
      overrides: [
        lockServiceProvider.overrideWithValue(_FakeLock(available: false)),
      ],
    );
    await show(tester, 'exportErrorLog');
    expect(find.byKey(const Key('lockSwitch')), findsNothing);
  });

  testUi('lock stays reachable after the phone screen lock is removed', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({'lockEnabled': true});
    await pumpL10nPage(
      tester,
      const SettingsPage(),
      db: db,
      overrides: [
        lockServiceProvider.overrideWithValue(_FakeLock(available: false)),
      ],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
    );
    await show(tester, 'lockSwitch');
    expect(find.byKey(const Key('lockSwitch')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await settle(tester);
    expect(container.read(settingsProvider).value!.lockEnabled, isFalse);
  });

  testUi('lock is not turned on once the screen lock is gone', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    final lock = _ChangingLock();
    await pumpL10nPage(
      tester,
      const SettingsPage(),
      db: db,
      overrides: [lockServiceProvider.overrideWithValue(lock)],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
    );
    lock.available = false;
    await show(tester, 'lockSwitch');
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await settle(tester);
    expect(lock.calls, 0);
    expect(container.read(settingsProvider).value!.lockEnabled, isFalse);
  });

  testUi('language and theme rows persist', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const SettingsPage(), db: db);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
    );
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
    await pumpL10nPage(
      tester,
      const SettingsPage(),
      db: db,
      overrides: [
        errorLogProvider.overrideWithValue(_FakeErrorLog(File('/x/e.log'))),
        fileSharerProvider.overrideWithValue((p) async => shared.add(p)),
      ],
    );
    await show(tester, 'exportErrorLog');
    await tester.tap(find.byKey(const Key('exportErrorLog')));
    await settle(tester);
    expect(shared, ['/x/e.log']);
  });

  testUi('export error log says when there is nothing to share', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    final shared = <String>[];
    await pumpL10nPage(
      tester,
      const SettingsPage(),
      db: db,
      overrides: [
        errorLogProvider.overrideWithValue(_FakeErrorLog(null)),
        fileSharerProvider.overrideWithValue((p) async => shared.add(p)),
      ],
    );
    await show(tester, 'exportErrorLog');
    await tester.tap(find.byKey(const Key('exportErrorLog')));
    await settle(tester);
    expect(shared, isEmpty);
    expect(find.text('No errors recorded'), findsOneWidget);
  });

  Future<void> scrollToHijri(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.byKey(const Key('hijriSwitch')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('hijriSwitch')));
    await settle(tester);
  }

  bool hijriSwitchValue(WidgetTester tester) => tester
      .widget<Switch>(
        find.descendant(
          of: find.byKey(const Key('hijriSwitch')),
          matching: find.byType(Switch),
        ),
      )
      .value;

  testUi('Hijri switch is on by default in Arabic and persists off', (
    tester,
  ) async {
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

  testUi('Hijri switch is off by default in English and turns on', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const SettingsPage(), db: db);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
    );
    await scrollToHijri(tester);
    expect(hijriSwitchValue(tester), isFalse);
    await tester.tap(find.byKey(const Key('hijriSwitch')));
    await settle(tester);
    expect(container.read(settingsProvider).value!.showHijri, isTrue);
    expect(hijriSwitchValue(tester), isTrue);
  });

  testUi('sections run General, Privacy & security, Doctor.AI', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(
      tester,
      const SettingsPage(),
      db: db,
      overrides: [lockServiceProvider.overrideWithValue(_FakeLock())],
    );
    // Tall surface so every row is built at once.
    tester.view.physicalSize = const Size(1080, 9000);
    addTearDown(tester.view.resetPhysicalSize);
    await settle(tester);
    double y(Finder f) => tester.getTopLeft(f).dy;
    final order = [
      find.text('General'),
      find.byKey(const Key('lang-system')),
      find.byKey(const Key('theme-system')),
      find.byKey(const Key('hijriSwitch')),
      find.text('Privacy & security'),
      find.byKey(const Key('lockSwitch')),
      find.byKey(const Key('aiConsentSwitch')),
      find.byKey(const Key('exportErrorLog')),
      find.text('Test connection'),
    ];
    for (var i = 1; i < order.length; i++) {
      expect(y(order[i - 1]), lessThan(y(order[i])), reason: '$i');
    }
    // The Doctor.AI card no longer repeats the consent switch.
    expect(find.text('Consent for Doctor.AI'), findsOneWidget);
  });

  testUi('consent switch in Privacy withdraws consent', (tester) async {
    SharedPreferences.setMockInitialValues({
      aiConsentKey: '2026-12-01T10:00:00.000',
    });
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const SettingsPage(), db: db);
    await show(tester, 'aiConsentSwitch');
    await tester.tap(find.byKey(const Key('aiConsentSwitch')));
    await settle(tester);
    expect(find.text('Consent withdrawn'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(aiConsentKey), isNull);
  });
}
