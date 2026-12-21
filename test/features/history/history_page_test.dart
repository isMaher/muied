import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show NotificationResponse, PendingNotificationRequest;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:mouid/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/notifications/notification_service.dart';
import 'package:mouid/features/history/history_page.dart';
import 'package:mouid/features/reminders/reminders_routes.dart';
import 'package:mouid/features/reminders/reminders_sync.dart';
import 'package:mouid/features/reminders/reminder_notifications.dart';

class _NoNotifications implements NotificationService {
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
  Future<void> cancel(int id) async {}
  @override
  Future<void> cancelAll() async {}
  @override
  Future<void> show(int id, String title, String body) async {}
  @override
  Future<List<PendingNotificationRequest>> pending() async => const [];
  @override
  Future<bool> refreshTimezone() async => false;
  @override
  Future<NotificationResponse?> launchResponse() async => null;
}

// Saturday 15 June 2024, noon.
final now = DateTime(2024, 6, 15, 12);

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
  }

  Future<void> pump(WidgetTester t, {String lang = 'en'}) async {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(_NoNotifications()),
        reminderClockProvider.overrideWithValue(() => now),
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
        GoRoute(path: '/history', builder: (_, _) => const HistoryPage()),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          locale: Locale(lang),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
        ),
      ),
    );
    await settle(t);
  }

  Future<void> openHistory(WidgetTester t, String label) async {
    await t.tap(find.text(label));
    await settle(t);
    expect(find.byType(HistoryPage), findsOneWidget);
  }

  Future<void> seed() async {
    final id = await db
        .into(db.medicines)
        .insert(
          MedicinesCompanion.insert(
            name: 'Panadol',
            timesOfDay: ['08:00'],
            startDate: DateTime(2024, 1, 1),
          ),
        );
    for (final d in [15, 14, 13, 12, 11]) {
      final at = DateTime(2024, 6, d, 8);
      await db
          .into(db.doseLogs)
          .insert(
            DoseLogsCompanion.insert(
              medicineId: id,
              scheduledAt: at,
              takenAt: Value(at),
            ),
          );
    }
  }

  testWidgets('empty state when there is no history', (t) async {
    await pump(t);
    await openHistory(t, 'History');
    expect(
      find.text('Your doses will show here once a medicine reminder is due.'),
      findsOneWidget,
    );
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('week view: overall %, per medicine row, day labels', (t) async {
    final handle = t.ensureSemantics();
    await t.runAsync(seed);
    await pump(t);
    await openHistory(t, 'History');

    expect(find.text('Your week'), findsOneWidget);
    // 5 of 7 due doses taken.
    expect(find.text('71%'), findsNWidgets(2));
    expect(find.text('Panadol'), findsOneWidget);
    expect(find.bySemanticsLabel('Sat 15 Jun: taken'), findsOneWidget);
    expect(find.bySemanticsLabel('Mon 10 Jun: missed'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Your week: 71%, 5 of 7 doses taken'),
      findsOneWidget,
    );

    await t.tap(find.text('30 days'));
    await t.pumpAndSettle();
    expect(find.text('Last 30 days'), findsOneWidget);
    expect(find.text('17%'), findsNWidgets(2)); // 5 of 30
    handle.dispose();
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Arabic labels and RTL at 360x690, no overflow', (t) async {
    t.view.physicalSize = const Size(360, 690);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(seed);
    await pump(t, lang: 'ar');
    await openHistory(t, 'السجل');
    expect(find.text('أسبوعك'), findsOneWidget);
    expect(find.text('7 أيام'), findsOneWidget);
    expect(find.text('90 يوماً'), findsOneWidget);
    expect(
      Directionality.of(t.element(find.byType(HistoryPage))),
      TextDirection.rtl,
    );
    await t.tap(find.text('90 يوماً'));
    await t.pumpAndSettle();
    expect(find.text('آخر 90 يوماً'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
