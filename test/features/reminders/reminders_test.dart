import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show NotificationResponse, NotificationResponseType;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/core/notifications/notification_routes.dart';
import 'package:mouid/core/notifications/notification_service.dart';
import 'package:mouid/app/router.dart' show routerProvider;
import 'package:mouid/app/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mouid/core/time/now.dart';
import 'package:mouid/features/reminders/reminders_routes.dart';
import 'package:mouid/features/reminders/reminders_sync.dart';

class FakeService implements NotificationService {
  final scheduled = <({int id, DateTime at, String? payload, bool daily})>[];
  final titles = <String>[];
  int cancelAllCalls = 0;
  @override
  Future<void> init() async {}
  int permissionRequests = 0;
  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime at, {
    String? payload,
    bool daily = false,
  }) async {
    scheduled.add((id: id, at: at, payload: payload, daily: daily));
    titles.add(title);
  }

  @override
  Future<void> cancel(int id) async {}
  int timezoneRefreshes = 0;
  @override
  Future<bool> refreshTimezone() async {
    timezoneRefreshes++;
    return false;
  }

  NotificationResponse? launch;
  @override
  Future<NotificationResponse?> launchResponse() async => launch;
  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled.clear();
    titles.clear();
  }
}

final now = DateTime(2024, 6, 15, 12);

/// Yields between calls so overlapping resyncs would interleave.
class SlowService extends FakeService {
  int active = 0;
  int maxActive = 0;
  int runs = 0;

  Future<void> _step() async {
    active++;
    if (active > maxActive) maxActive = active;
    await Future<void>.delayed(const Duration(milliseconds: 1));
    active--;
  }

  @override
  Future<void> cancelAll() async {
    runs++;
    await _step();
    await super.cancelAll();
  }

  @override
  Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime at, {
    String? payload,
    bool daily = false,
  }) async {
    await _step();
    await super.schedule(id, title, body, at, payload: payload, daily: daily);
  }
}

void main() {
  late AppDatabase db;
  late FakeService fake;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fake = FakeService();
  });
  tearDown(() => db.close());

  Future<ProviderContainer> pump(
    WidgetTester t, {
    String lang = 'en',
    String start = '/reminders',
  }) async {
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
      initialLocation: start,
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
    return container;
  }

  testWidgets('today list marks a dose taken, twice leaves one row', (t) async {
    await t.runAsync(
      () => db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Panadol',
              timesOfDay: ['08:00'],
              startDate: DateTime(2024, 1, 1),
            ),
          ),
    );
    await pump(t);
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    expect(find.text('Panadol'), findsWidgets);
    await t.tap(find.text('Taken'));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    expect(find.text('Taken'), findsOneWidget); // now a chip, no button
    final logs = await t.runAsync(() => db.select(db.doseLogs).get());
    expect(logs, hasLength(1));
    expect(logs!.single.takenAt, isNotNull);
  });

  test('saving medicine triggers resync with fake service', () async {
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(fake),
        reminderLanguageProvider.overrideWithValue(() => 'en'),
      ],
    );
    addTearDown(c.dispose);
    await c
        .read(medicinesRepositoryProvider)
        .add(
          MedicinesCompanion.insert(
            name: 'm',
            timesOfDay: ['08:00', '20:00'],
            startDate: DateTime(2024, 1, 1),
          ),
        );
    await c.read(remindersSyncProvider).resyncAll(now);
    expect(fake.cancelAllCalls, 1);
    // No end date: one daily repeating notification per time of day.
    expect(fake.scheduled.map((e) => e.daily), [true, true]);
    expect(fake.scheduled.map((e) => e.at), [
      DateTime(2024, 6, 16, 8),
      DateTime(2024, 6, 15, 20),
    ]);
    expect(fake.scheduled.map((e) => e.payload), [
      'dose|1|08:00',
      'dose|1|20:00',
    ]);
  });

  test('concurrent resyncs run one at a time and coalesce', () async {
    final slow = SlowService();
    final c = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(c.dispose);
    await c
        .read(medicinesRepositoryProvider)
        .add(
          MedicinesCompanion.insert(
            name: 'm',
            timesOfDay: ['08:00', '20:00'],
            startDate: DateTime(2024, 1, 1),
            endDate: Value(DateTime(2024, 6, 20)),
          ),
        );
    final sync = RemindersSync(
      medicines: c.read(medicinesRepositoryProvider),
      appointments: c.read(appointmentsRepositoryProvider),
      service: slow,
      languageCode: () => 'en',
    );
    await Future.wait([
      sync.resyncAll(now),
      sync.resyncAll(now),
      sync.resyncAll(now),
      sync.resyncAll(now),
    ]);
    expect(slow.maxActive, 1);
    // The first run, then one coalesced run for the three that waited.
    expect(slow.runs, 2);
    expect(slow.scheduled, hasLength(11)); // 15th 20:00 .. 20th 20:00
    expect(slow.scheduled.map((e) => e.id).toSet(), hasLength(11));
  });

  test('course with an end date gets bounded one-offs', () async {
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(fake),
        reminderLanguageProvider.overrideWithValue(() => 'en'),
      ],
    );
    addTearDown(c.dispose);
    await c
        .read(medicinesRepositoryProvider)
        .add(
          MedicinesCompanion.insert(
            name: 'm',
            timesOfDay: ['08:00', '20:00'],
            startDate: DateTime(2024, 1, 1),
            endDate: Value(DateTime(2024, 12, 31)),
          ),
        );
    final sync = RemindersSync(
      medicines: c.read(medicinesRepositoryProvider),
      appointments: c.read(appointmentsRepositoryProvider),
      service: fake,
      languageCode: () => 'en',
      budget: 20,
    );
    await sync.resyncAll(now);
    expect(fake.scheduled, hasLength(20));
    expect(fake.scheduled.any((e) => e.daily), isFalse);
    expect(fake.scheduled.first.at, DateTime(2024, 6, 15, 20));
  });

  test('Taken on a daily notification logs the latest occurrence', () async {
    final c = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(c.dispose);
    final repo = c.read(medicinesRepositoryProvider);
    final id = await repo.add(
      MedicinesCompanion.insert(
        name: 'm',
        timesOfDay: ['20:00'],
        startDate: DateTime(2024, 1, 1),
      ),
    );
    final r = NotificationResponse(
      notificationResponseType:
          NotificationResponseType.selectedNotificationAction,
      actionId: takenActionId,
      payload: 'dose|$id|20:00',
    );
    // Tapped just after midnight: the dose was yesterday at 20:00.
    await handleNotificationResponse(
      r,
      repo,
      clock: () => DateTime(2024, 6, 16, 0, 10),
    );
    final logs = await db.select(db.doseLogs).get();
    expect(logs.single.scheduledAt, DateTime(2024, 6, 15, 20));
  });

  test(
    'medicine with past end date or empty times schedules nothing',
    () async {
      final c = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(fake),
          reminderLanguageProvider.overrideWithValue(() => 'en'),
        ],
      );
      addTearDown(c.dispose);
      final repo = c.read(medicinesRepositoryProvider);
      await repo.add(
        MedicinesCompanion.insert(
          name: 'ended',
          timesOfDay: ['20:00'],
          startDate: DateTime(2024, 1, 1),
          endDate: Value(DateTime(2024, 6, 1)),
        ),
      );
      await repo.add(
        MedicinesCompanion.insert(
          name: 'empty',
          timesOfDay: [],
          startDate: DateTime(2024, 1, 1),
        ),
      );
      await c.read(remindersSyncProvider).resyncAll(now);
      expect(fake.scheduled, isEmpty);
    },
  );

  test('past appointment schedules nothing, future schedules two', () async {
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(fake),
        reminderLanguageProvider.overrideWithValue(() => 'ar'),
      ],
    );
    addTearDown(c.dispose);
    final repo = c.read(appointmentsRepositoryProvider);
    await repo.add(
      AppointmentsCompanion.insert(
        title: 'old',
        scheduledAt: DateTime(2024, 6, 1),
      ),
    );
    await c.read(remindersSyncProvider).resyncAll(now);
    expect(fake.scheduled, isEmpty);
    await repo.add(
      AppointmentsCompanion.insert(
        title: 'new',
        scheduledAt: DateTime(2024, 6, 20, 10),
      ),
    );
    await c.read(remindersSyncProvider).resyncAll(now);
    expect(fake.scheduled, hasLength(2));
  });

  test(
    'Taken action is idempotent through handleNotificationResponse',
    () async {
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      final repo = c.read(medicinesRepositoryProvider);
      final id = await repo.add(
        MedicinesCompanion.insert(
          name: 'm',
          timesOfDay: ['08:00'],
          startDate: DateTime(2024, 1, 1),
        ),
      );
      final at = DateTime(2024, 6, 15, 8);
      final payload = dosePayload(id, at);
      expect(parseDosePayload(payload)!.scheduled, at);
      final r = NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: takenActionId,
        payload: payload,
      );
      await handleNotificationResponse(r, repo, clock: () => now);
      await handleNotificationResponse(r, repo, clock: () => now);
      expect(await db.select(db.doseLogs).get(), hasLength(1));
    },
  );

  testWidgets(
    'appointment form requires a date, then rejects a non-future time',
    (t) async {
      t.view.physicalSize = const Size(360 * 3, 1400 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await pump(t, start: '/reminders/appointment/new');
      await t.enterText(find.byType(TextFormField).first, 'Checkup');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Required'), findsOneWidget);

      await t.tap(find.byKey(const Key('appointment-date')));
      await t.pumpAndSettle();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      await t.tap(find.text('OK')); // time picker, initial == now (not future)
      await t.pumpAndSettle();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Pick a date and time in the future'), findsOneWidget);
      expect(await t.runAsync(() => db.select(db.appointments).get()), isEmpty);
    },
  );

  testWidgets('appointment form asks before dropping unsaved changes', (
    t,
  ) async {
    t.view.physicalSize = const Size(360 * 3, 1400 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await pump(t, start: '/reminders/appointment/new');
    await t.enterText(find.byType(TextFormField).first, 'Checkup');
    await t.pump();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('discard-keep')));
    await t.pumpAndSettle();
    expect(find.text('Checkup'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('discard-confirm')));
    await t.pumpAndSettle();
    expect(find.text('Checkup'), findsNothing);
    expect(find.text('Discard changes?'), findsNothing);
    expect(await t.runAsync(() => db.select(db.appointments).get()), isEmpty);
  });

  testWidgets('medicine form needs a time; arabic renders at 360 wide', (
    t,
  ) async {
    t.view.physicalSize = const Size(360 * 3, 1400 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await pump(t, lang: 'ar', start: '/reminders/medicine/new');
    expect(find.text('دواء جديد'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, 'دواء');
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();
    expect(find.text('أضف وقتاً واحداً على الأقل'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('reminders page renders in arabic at 360 wide', (t) async {
    t.view.physicalSize = const Size(360 * 3, 690 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await pump(t, lang: 'ar');
    expect(find.text('إضافة تذكير'), findsOneWidget);
    await t.tap(find.text('المواعيد'));
    await t.pumpAndSettle();
    await t.tap(find.text('إضافة تذكير'));
    await t.pumpAndSettle();
    expect(find.text('موعد'), findsOneWidget);
    expect(find.text('تذكير دواء'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('medicine form shows the source record from ?recordId', (
    t,
  ) async {
    await t.runAsync(
      () => db
          .into(db.records)
          .insert(
            RecordsCompanion.insert(
              type: RecordType.visit,
              title: 'Cardio visit',
              date: DateTime(2024, 6, 1),
            ),
          ),
    );
    await pump(t, start: '/reminders/medicine/new?recordId=1');
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    expect(find.text('From record: Cardio visit'), findsOneWidget);
  });

  group('arabic 360x690 has no overflow', () {
    void phone(WidgetTester t) {
      t.view.physicalSize = const Size(360 * 3, 690 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
    }

    testWidgets('page with doses, appointments and medicines', (t) async {
      phone(t);
      await t.runAsync(() async {
        await db
            .into(db.medicines)
            .insert(
              MedicinesCompanion.insert(
                name: 'باراسيتامول طويل الاسم جداً للاختبار',
                timesOfDay: ['08:00', '12:30', '21:00'],
                startDate: DateTime(2024, 1, 1),
                dose: const Value('500 ملغ مرتين يومياً بعد الأكل'),
              ),
            );
        await db
            .into(db.appointments)
            .insert(
              AppointmentsCompanion.insert(
                title: 'موعد متابعة مع طبيب القلب في المستشفى',
                scheduledAt: DateTime(2024, 6, 17, 10),
                hospital: const Value('مستشفى الملك فهد التخصصي'),
              ),
            );
      });
      await pump(t, lang: 'ar');
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('بعد يومين'), findsOneWidget);
      expect(find.text('فاتت'), findsWidgets);
      expect(t.takeException(), isNull);
      await t.tap(find.text('الأدوية').first);
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
    });

    testWidgets('add sheet', (t) async {
      phone(t);
      await pump(t, lang: 'ar');
      await t.tap(find.text('إضافة تذكير'));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('تذكير دواء'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('medicine form with a time pill', (t) async {
      phone(t);
      await pump(t, lang: 'ar', start: '/reminders/medicine/new');
      expect(find.text('إضافة وقت'), findsOneWidget);
      expect(find.text('إلغاء'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('appointment form', (t) async {
      phone(t);
      await pump(t, lang: 'ar', start: '/reminders/appointment/new');
      expect(find.text('إلغاء'), findsOneWidget);
      expect(find.text('ذكّرني قبل'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('notification taps', () {
    test('payload maps to a screen', () {
      expect(routeForNotificationPayload('dose|3|20:00'), '/reminders');
      expect(routeForNotificationPayload(dosePayload(3, now)), '/reminders');
      expect(
        routeForNotificationPayload('appointment|7'),
        '/reminders/appointment/7',
      );
      expect(routeForNotificationPayload('appointment|x'), isNull);
      expect(routeForNotificationPayload(null), isNull);
    });

    test('a tap navigates; Taken logs and stays put', () async {
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      final repo = c.read(medicinesRepositoryProvider);
      final id = await repo.add(
        MedicinesCompanion.insert(
          name: 'm',
          timesOfDay: ['08:00'],
          startDate: DateTime(2024, 1, 1),
        ),
      );
      final went = <String>[];
      await dispatchNotificationResponse(
        const NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          payload: 'appointment|7',
        ),
        repo: repo,
        go: went.add,
      );
      await dispatchNotificationResponse(
        NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotificationAction,
          actionId: takenActionId,
          payload: 'dose|$id|08:00',
        ),
        repo: repo,
        go: went.add,
        clock: () => now,
      );
      expect(went, ['/reminders/appointment/7']);
      expect(await db.select(db.doseLogs).get(), hasLength(1));
    });

    testWidgets('cold launch from a notification opens its screen', (t) async {
      fake.launch = const NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotification,
        payload: 'appointment|5',
      );
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const Text('home')),
          GoRoute(
            path: '/reminders',
            builder: (_, _) => const Text('reminders'),
            routes: [
              GoRoute(
                path: 'appointment/:id',
                builder: (_, s) => Text('appt ${s.pathParameters['id']}'),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(fake),
          reminderClockProvider.overrideWithValue(() => now),
          reminderLanguageProvider.overrideWithValue(() => 'en'),
          routerProvider.overrideWithValue(router),
        ],
      );
      addTearDown(container.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      expect(find.text('home'), findsOneWidget);
      await t.runAsync(() => initReminders(container));
      await t.pumpAndSettle();
      expect(find.text('appt 5'), findsOneWidget);
      expect(fake.permissionRequests, 0, reason: 'no prompt at launch');
    });
  });

  test('saving a reminder asks for permission, then resyncs', () async {
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(fake),
        reminderLanguageProvider.overrideWithValue(() => 'en'),
      ],
    );
    addTearDown(c.dispose);
    await c
        .read(appointmentsRepositoryProvider)
        .add(
          AppointmentsCompanion.insert(
            title: 'new',
            scheduledAt: DateTime(2024, 6, 20, 10),
          ),
        );
    await c.read(remindersSyncProvider).afterReminderSaved(now);
    expect(fake.permissionRequests, 1);
    expect(fake.scheduled, hasLength(2));
  });

  test('notification text follows the app language and its changes', () async {
    SharedPreferences.setMockInitialValues({'locale': 'ar'});
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(fake),
        reminderClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    await c
        .read(medicinesRepositoryProvider)
        .add(
          MedicinesCompanion.insert(
            name: 'm',
            timesOfDay: ['20:00'],
            startDate: DateTime(2024, 1, 1),
          ),
        );
    await initReminders(c);
    addTearDown(resyncOnLocaleChange(c));
    expect(fake.titles, ['حان وقت دوائك']);
    await c.read(settingsProvider.notifier).setLocale(const Locale('en'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(fake.cancelAllCalls, 2);
    expect(fake.titles, ['Time for your medicine']);
  });

  testWidgets('returning to the app refreshes the timezone and resyncs', (
    t,
  ) async {
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(fake),
        reminderClockProvider.overrideWithValue(() => now),
        reminderLanguageProvider.overrideWithValue(() => 'en'),
      ],
    );
    addTearDown(c.dispose);
    final listener = resyncOnResume(c);
    addTearDown(listener.dispose);
    for (final st in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    expect(fake.cancelAllCalls, 0);
    await t.runAsync(() async {
      for (final st in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(st);
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    expect(fake.timezoneRefreshes, 1);
    expect(fake.cancelAllCalls, 1);
  });

  testWidgets('a due dose can be skipped, and the skip undone', (t) async {
    await t.runAsync(
      () => db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Panadol',
              timesOfDay: ['08:00'],
              startDate: DateTime(2024, 1, 1),
            ),
          ),
    );
    await pump(t);
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    await t.tap(find.text('Skip'));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    expect(find.text('Skipped'), findsOneWidget);
    expect(find.text('Dose skipped'), findsOneWidget);
    var logs = await t.runAsync(() => db.select(db.doseLogs).get());
    expect(logs!.single.skippedAt, now);
    expect(logs.single.takenAt, isNull);

    await t.tap(
      find.descendant(of: find.byType(SnackBar), matching: find.text('Undo')),
    );
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    logs = await t.runAsync(() => db.select(db.doseLogs).get());
    expect(logs, isEmpty);
    expect(find.text('Skipped'), findsNothing);
    expect(find.text('Taken'), findsOneWidget);
  });

  testWidgets('taken is undone from the row', (t) async {
    await t.runAsync(
      () => db
          .into(db.medicines)
          .insert(
            MedicinesCompanion.insert(
              name: 'Panadol',
              timesOfDay: ['11:30'],
              startDate: DateTime(2024, 1, 1),
            ),
          ),
    );
    await pump(t);
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    // 12-hour, as the test device is set; one formatter for every time.
    expect(find.text('11:30 AM'), findsWidgets);
    await t.tap(find.text('Taken'));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    expect(find.text('Dose marked as taken'), findsOneWidget);
    await t.tap(
      find
          .descendant(of: find.byType(ListView), matching: find.text('Undo'))
          .first,
    );
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    expect(await t.runAsync(() => db.select(db.doseLogs).get()), isEmpty);
  });

  test('Taken from a notification replaces an earlier skip', () async {
    final c = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(c.dispose);
    final repo = c.read(medicinesRepositoryProvider);
    final id = await repo.add(
      MedicinesCompanion.insert(
        name: 'm',
        timesOfDay: ['08:00'],
        startDate: DateTime(2024, 1, 1),
      ),
    );
    await repo.markSkipped(id, DateTime(2024, 6, 15, 8), now);
    await handleNotificationResponse(
      NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: takenActionId,
        payload: 'dose|$id|08:00',
      ),
      repo,
      clock: () => now,
    );
    final logs = await db.select(db.doseLogs).get();
    expect(logs, hasLength(1));
    expect(logs.single.takenAt, now);
    expect(logs.single.skippedAt, isNull);
  });
}
