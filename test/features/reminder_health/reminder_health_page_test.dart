import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/more/more_page.dart';
import 'package:mouid/features/reminder_health/reminder_health_page.dart';
import 'package:mouid/features/reminder_health/reminder_health_platform.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/harness.dart';
import '../more/l10n_harness.dart';

class FakeHealth implements ReminderHealthPlatform {
  FakeHealth(this.snap);
  ReminderHealthSnapshot snap;
  final opened = <SettingTarget>[];
  var tests = 0;
  var failTest = false;

  @override
  Future<ReminderHealthSnapshot> check() async => snap;

  @override
  Future<void> open(SettingTarget target) async => opened.add(target);

  @override
  Future<void> sendTest({
    required String channelName,
    required String title,
    required String body,
    Duration delay = const Duration(seconds: 10),
  }) async {
    tests++;
    if (failTest) throw StateError('no plugin');
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<FakeHealth> pump(
    WidgetTester tester,
    ReminderHealthSnapshot snap, {
    String lang = 'en',
  }) async {
    final fake = FakeHealth(snap);
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(
      tester,
      const ReminderHealthPage(),
      db: db,
      lang: lang,
      overrides: [reminderHealthPlatformProvider.overrideWithValue(fake)],
    );
    return fake;
  }

  testUi('each ✗ opens its system setting', (tester) async {
    final fake = await pump(
      tester,
      const ReminderHealthSnapshot(
        notifications: false,
        exactAlarms: false,
        battery: false,
      ),
    );
    expect(find.text('3 things to fix'), findsOneWidget);
    // Three rows plus the one in the intro text.
    expect(find.byIcon(Icons.close_rounded), findsNWidgets(4));
    await tester.tap(find.byKey(const Key('check-notifications')));
    await tester.tap(find.byKey(const Key('check-exactAlarms')));
    await tester.tap(find.byKey(const Key('check-battery')));
    await tester.pump();
    expect(fake.opened, [
      SettingTarget.notifications,
      SettingTarget.exactAlarms,
      SettingTarget.battery,
    ]);
  });

  testUi('all ✓ shows ready, hides rows that do not apply', (tester) async {
    final fake = await pump(
      tester,
      ReminderHealthSnapshot(
        notifications: true,
        nextAlarm: DateTime.now().add(const Duration(minutes: 5)),
        pendingCount: 4,
      ),
    );
    expect(find.text('Reminders are set up'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byKey(const Key('check-exactAlarms')), findsNothing);
    expect(find.byKey(const Key('check-battery')), findsNothing);
    expect(find.textContaining(RegExp('Today|Tomorrow')), findsOneWidget);
    await tester.tap(find.byKey(const Key('check-notifications')));
    await tester.pump();
    expect(fake.opened, isEmpty);
  });

  testUi('no pending reminders says none scheduled', (tester) async {
    await pump(tester, const ReminderHealthSnapshot(notifications: true));
    expect(find.text('No reminders scheduled'), findsOneWidget);
  });

  testUi('send test reminder schedules one and confirms', (tester) async {
    final fake = await pump(tester, const ReminderHealthSnapshot());
    await tester.tap(find.byKey(const Key('sendTestReminder')));
    await settle(tester);
    expect(fake.tests, 1);
    expect(find.textContaining('about 10 seconds'), findsOneWidget);
  });

  testUi('a failed test reminder says so', (tester) async {
    final fake = FakeHealth(const ReminderHealthSnapshot())..failTest = true;
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(
      tester,
      const ReminderHealthPage(),
      db: db,
      overrides: [reminderHealthPlatformProvider.overrideWithValue(fake)],
    );
    await tester.tap(find.byKey(const Key('sendTestReminder')));
    await settle(tester);
    expect(find.text('Could not send the test reminder'), findsOneWidget);
  });

  testUi('help link opens the help page', (tester) async {
    await pump(tester, const ReminderHealthSnapshot());
    await tester.tap(find.byKey(const Key('openHelp')));
    await settle(tester);
    expect(find.text('at /more/help'), findsOneWidget);
  });

  testUi('renders in ar without overflow', (tester) async {
    await pump(
      tester,
      ReminderHealthSnapshot(
        notifications: false,
        exactAlarms: true,
        battery: false,
        nextAlarm: DateTime.now().add(const Duration(days: 3)),
      ),
      lang: 'ar',
    );
    expect(find.text('فحص التذكيرات'), findsOneWidget);
    expect(find.text('بندان يحتاجان إصلاحاً'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testUi('more lists reminder check and help', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const MorePage(), db: db);
    await tester.scrollUntilVisible(
      find.text('Help and questions'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Help and questions'));
    await settle(tester);
    expect(find.text('at /more/help'), findsOneWidget);
  });

  testUi('more opens the reminder check', (tester) async {
    final db = memoryDb();
    addTearDown(db.close);
    await pumpL10nPage(tester, const MorePage(), db: db);
    await tester.tap(find.text('Reminder check'));
    await settle(tester);
    expect(find.text('at /more/reminder-check'), findsOneWidget);
  });
}
