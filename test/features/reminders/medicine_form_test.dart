import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/core/notifications/notification_service.dart';
import 'package:mouid/core/time/now.dart';
import 'package:mouid/features/reminders/medicine_form_page.dart'
    show nextFullHour;
import 'package:mouid/features/reminders/reminders_routes.dart';
import 'package:mouid/features/reminders/reminders_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reminders_test.dart' show FakeService;

// Saturday noon.
final now = DateTime(2024, 6, 15, 12);

void main() {
  late AppDatabase db;
  late FakeService fake;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fake = FakeService();
  });
  tearDown(() => db.close());

  Future<void> pump(
    WidgetTester t, {
    String lang = 'en',
    String start = '/reminders/medicine/new',
    double height = 1600,
  }) async {
    t.view.physicalSize = Size(360 * 3, height * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(fake),
        reminderClockProvider.overrideWithValue(() => now),
        clockProvider.overrideWithValue(() => now),
        reminderLanguageProvider.overrideWithValue(() => lang),
      ],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: '/reminders',
      routes: [
        GoRoute(
          path: '/reminders',
          builder: (_, _) => const RemindersPage(),
          routes: remindersSubRoutes(),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          locale: Locale(lang),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
        ),
      ),
    );
    await t.pumpAndSettle();
    if (start != '/reminders') {
      router.push(start);
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pumpAndSettle();
    }
  }

  /// Lets the database and the resync finish, then the UI.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await t.pumpAndSettle();
    }
  }

  Future<void> pickType(WidgetTester t, String label) async {
    await t.tap(find.byKey(const Key('schedule-type')));
    await t.pumpAndSettle();
    await t.tap(find.text(label).last);
    await t.pumpAndSettle();
  }

  Future<Medicine> saveAndRead(WidgetTester t) async {
    await t.enterText(find.byType(TextFormField).first, 'Pill');
    await t.tap(find.text('Save'));
    await settle(t);
    return (await t.runAsync(() => db.select(db.medicines).getSingle()))!;
  }

  test('next full hour wraps at midnight', () {
    expect(nextFullHour(DateTime(2024, 6, 15, 12)), '13:00');
    expect(nextFullHour(DateTime(2024, 6, 15, 8, 59)), '09:00');
    expect(nextFullHour(DateTime(2024, 6, 15, 23, 10)), '00:00');
  });

  testWidgets('a new medicine starts with the next full hour and saves daily', (
    t,
  ) async {
    await pump(t);
    expect(find.text('13:00'), findsOneWidget);
    expect(find.text('Every day'), findsOneWidget);
    final m = await saveAndRead(t);
    expect(m.scheduleType, ScheduleType.daily);
    expect(m.timesOfDay, ['13:00']);
    expect(fake.scheduled.single.daily, isTrue);
  });

  testWidgets('specific days saves the weekday mask and uses one-offs', (
    t,
  ) async {
    await pump(t);
    await pickType(t, 'Specific days');
    // Saturday (today) starts selected; add Monday, drop Saturday.
    await t.tap(find.byKey(const Key('weekday-1')));
    await t.pump();
    await t.tap(find.byKey(const Key('weekday-6')));
    await t.pump();
    final m = await saveAndRead(t);
    expect(m.scheduleType, ScheduleType.weekdays);
    expect(m.weekdays, 1); // Monday only
    expect(m.intervalDays, isNull);
    expect(fake.scheduled, isNotEmpty);
    expect(fake.scheduled.every((e) => !e.daily), isTrue);
    expect(
      fake.scheduled.every((e) => e.at.weekday == DateTime.monday),
      isTrue,
    );
  });

  testWidgets('specific days needs at least one day', (t) async {
    await pump(t);
    await pickType(t, 'Specific days');
    await t.tap(find.byKey(const Key('weekday-6')));
    await t.pump();
    await t.enterText(find.byType(TextFormField).first, 'Pill');
    await t.tap(find.text('Save'));
    await settle(t);
    expect(find.text('Pick at least one day'), findsOneWidget);
    expect(await t.runAsync(() => db.select(db.medicines).get()), isEmpty);
  });

  testWidgets('every few days saves the interval', (t) async {
    await pump(t);
    await pickType(t, 'Every few days');
    await t.tap(find.byKey(const Key('interval-days')));
    await t.pumpAndSettle();
    await t.tap(find.text('Every 3 days').last);
    await t.pumpAndSettle();
    final m = await saveAndRead(t);
    expect(m.scheduleType, ScheduleType.everyNDays);
    expect(m.intervalDays, 3);
    expect(fake.scheduled.map((e) => e.at).take(2), [
      DateTime(2024, 6, 15, 13),
      DateTime(2024, 6, 18, 13),
    ]);
  });

  testWidgets('every few hours stores the window and its times', (t) async {
    await pump(t);
    await pickType(t, 'Every few hours');
    // Defaults: every 8 hours, 08:00 to 22:00.
    expect(find.text('Add time'), findsNothing);
    final m = await saveAndRead(t);
    expect(m.scheduleType, ScheduleType.everyNHours);
    expect(m.intervalHours, 8);
    expect((m.hoursFrom, m.hoursUntil), ('08:00', '22:00'));
    expect(m.timesOfDay, ['08:00', '16:00']);
    expect(fake.scheduled.first.at, DateTime(2024, 6, 15, 16));
    expect(fake.scheduled.every((e) => !e.daily), isTrue);
  });

  testWidgets('as needed has no alarm and is logged from Reminders', (t) async {
    await pump(t);
    await pickType(t, 'As needed');
    expect(find.textContaining('No alarm'), findsOneWidget);
    final m = await saveAndRead(t);
    expect(m.scheduleType, ScheduleType.asNeeded);
    expect(m.timesOfDay, isEmpty);
    expect(fake.scheduled, isEmpty);
    // Back on the Reminders page.
    await settle(t);
    expect(find.text('As needed'), findsOneWidget);
    await t.tap(find.byKey(Key('log-dose-${m.id}')));
    await settle(t);
    final logs = await t.runAsync(() => db.select(db.doseLogs).get());
    expect(logs!.single.takenAt, now);
    expect(find.text('Dose logged'), findsOneWidget);
    // The logged dose shows on Today as taken.
    expect(find.text('Taken'), findsWidgets);
  });

  group('unsaved changes', () {
    testWidgets('an untouched form closes without asking', (t) async {
      await pump(t);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('New medicine'), findsNothing);
    });

    testWidgets('a dirty form asks; keep editing stays, discard leaves', (
      t,
    ) async {
      await pump(t);
      await t.enterText(find.byType(TextFormField).first, 'Pill');
      await t.pump();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await t.tap(find.text('Keep editing'));
      await t.pumpAndSettle();
      expect(find.text('New medicine'), findsOneWidget);

      // System back goes through the same guard.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await t.tap(find.text('Discard'));
      await t.pumpAndSettle();
      expect(find.text('New medicine'), findsNothing);
      expect(await t.runAsync(() => db.select(db.medicines).get()), isEmpty);
    });

    testWidgets('changing only the schedule type counts as a change', (
      t,
    ) async {
      await pump(t);
      await pickType(t, 'As needed');
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
    });

    testWidgets('saving leaves without asking', (t) async {
      await pump(t);
      await saveAndRead(t);
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('New medicine'), findsNothing);
    });
  });

  testWidgets('arabic at 360x690 has no overflow for any schedule type', (
    t,
  ) async {
    await pump(t, lang: 'ar', height: 690);
    for (final label in [
      'كل عدة أيام',
      'أيام محددة',
      'كل عدة ساعات',
      'عند الحاجة',
      'كل يوم',
    ]) {
      await pickType(t, label);
      expect(t.takeException(), isNull, reason: label);
    }
  });
}
