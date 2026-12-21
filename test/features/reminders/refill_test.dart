import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show
        NotificationResponse,
        NotificationResponseType,
        PendingNotificationRequest;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/settings.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/notifications/notification_service.dart';
import 'package:mouid/features/reminders/data/medicines_repository.dart';
import 'package:mouid/features/reminders/reminders_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mouid/features/reminders/reminder_notifications.dart';

/// Records the notifications shown right away.
class _ShowService implements NotificationService {
  final shown = <(int, String, String)>[];
  @override
  Future<void> show(int id, String title, String body) async =>
      shown.add((id, title, body));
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
  Future<bool> refreshTimezone() async => false;
  @override
  Future<NotificationResponse?> launchResponse() async => null;
  @override
  Future<List<PendingNotificationRequest>> pending() async => const [];
}

final day = DateTime(2024, 6, 15);
DateTime slot(int i) => day.add(Duration(hours: i));

void main() {
  late AppDatabase db;
  late MedicinesRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = MedicinesRepository(db);
  });
  tearDown(() => db.close());

  Future<int> addMed({int? left, int perDose = 1, int refillAt = 7}) =>
      repo.add(
        MedicinesCompanion.insert(
          name: 'Metformin',
          timesOfDay: ['08:00'],
          startDate: DateTime(2024, 1, 1),
          pillsLeft: Value(left),
          pillsPerDose: Value(perDose),
          refillAt: Value(refillAt),
        ),
      );

  Future<int?> left(int id) async => (await repo.byId(id))!.pillsLeft;

  group('pills left', () {
    test('a taken dose subtracts one; undo gives it back', () async {
      final id = await addMed(left: 30);
      await repo.markTaken(id, slot(8), slot(8));
      expect(await left(id), 29);
      await repo.clearDose(id, slot(8));
      expect(await left(id), 30);
    });

    test('subtracts the pills per dose', () async {
      final id = await addMed(left: 30, perDose: 2);
      await repo.markTaken(id, slot(8), slot(8));
      expect(await left(id), 28);
    });

    test('taking the same dose twice subtracts once', () async {
      final id = await addMed(left: 30);
      await repo.markTaken(id, slot(8), slot(8));
      await repo.markTaken(id, slot(8), slot(9));
      expect(await left(id), 29);
    });

    test(
      'skip does not subtract; switching taken to skipped gives back',
      () async {
        final id = await addMed(left: 30);
        await repo.markSkipped(id, slot(8), slot(8));
        expect(await left(id), 30);
        await repo.markTaken(id, slot(8), slot(8));
        expect(await left(id), 29);
        await repo.markSkipped(id, slot(8), slot(8));
        expect(await left(id), 30);
        await repo.clearDose(id, slot(8));
        expect(await left(id), 30);
      },
    );

    test('never below zero', () async {
      final id = await addMed(left: 1, perDose: 2);
      await repo.markTaken(id, slot(8), slot(8));
      expect(await left(id), 0);
    });

    test('tracking off: pills left stays null', () async {
      final id = await addMed();
      expect(await repo.markTaken(id, slot(8), slot(8)), isNull);
      expect(await left(id), isNull);
    });

    test('reports running low only when crossing the threshold', () async {
      final id = await addMed(left: 9);
      expect(await repo.markTaken(id, slot(1), slot(1)), isNull); // 8
      final low = await repo.markTaken(id, slot(2), slot(2)); // 7
      expect(low?.pillsLeft, 7);
      expect(await repo.markTaken(id, slot(3), slot(3)), isNull); // 6
    });

    test('I refilled sets a new count', () async {
      final id = await addMed(left: 3);
      await repo.setPillsLeft(id, 60);
      expect(await left(id), 60);
    });
  });

  group('running low notification', () {
    late _ShowService service;

    setUp(() => service = _ShowService());

    Future<ProviderContainer> container({
      required bool lock,
      String lang = 'en',
    }) async {
      SharedPreferences.setMockInitialValues({'lockEnabled': lock});
      final c = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(service),
          reminderClockProvider.overrideWithValue(() => day),
          reminderLanguageProvider.overrideWithValue(() => lang),
        ],
      );
      addTearDown(c.dispose);
      await c.read(settingsProvider.future);
      return c;
    }

    test('shows once when the count reaches the threshold', () async {
      final c = await container(lock: false);
      final id = await addMed(left: 9);
      final sync = c.read(remindersSyncProvider);
      for (var i = 1; i <= 4; i++) {
        await sync.markTaken(id, slot(i), slot(i));
      }
      expect(await left(id), 5);
      expect(service.shown, [
        (
          refillNotificationId(id),
          'Refill soon',
          'Running low: Metformin, 7 left',
        ),
      ]);
    });

    test('app lock on: generic text without the name', () async {
      final c = await container(lock: true);
      final id = await addMed(left: 8);
      await c.read(remindersSyncProvider).markTaken(id, slot(1), slot(1));
      expect(service.shown, [
        (refillNotificationId(id), 'Refill soon', 'A medicine is running low'),
      ]);
    });

    test('Arabic text', () async {
      final c = await container(lock: false, lang: 'ar');
      final id = await addMed(left: 8);
      await c.read(remindersSyncProvider).markTaken(id, slot(1), slot(1));
      expect(service.shown.single.$3, contains('Metformin'));
      expect(service.shown.single.$3, contains('بقي 7'));
    });

    test('the Taken action on a notification also warns', () async {
      final id = await addMed(left: 8);
      await handleNotificationResponse(
        NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotificationAction,
          actionId: takenActionId,
          payload: dosePayload(id, slot(1)),
        ),
        repo,
        service: service,
        languageCode: () => 'en',
        clock: () => slot(1),
        hideNames: () => true,
      );
      expect(await left(id), 7);
      expect(service.shown.single.$3, 'A medicine is running low');
    });
  });
}
