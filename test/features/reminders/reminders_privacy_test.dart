import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show NotificationResponse, PendingNotificationRequest;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/app/settings.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/core/notifications/notification_service.dart';
import 'package:mouid/features/reminders/reminders_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Records the text of every scheduled notification.
class _TextService implements NotificationService {
  final texts = <(String, String)>[];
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
  }) async => texts.add((title, body));
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<void> cancelAll() async => texts.clear();
  @override
  Future<bool> refreshTimezone() async => false;
  @override
  Future<NotificationResponse?> launchResponse() async => null;
  @override
  Future<List<PendingNotificationRequest>> pending() async => const [];
}

final now = DateTime(2024, 6, 15, 12);

void main() {
  late AppDatabase db;
  late _TextService service;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = _TextService();
  });
  tearDown(() => db.close());

  Future<ProviderContainer> container({
    required bool lock,
    String lang = 'en',
  }) async {
    SharedPreferences.setMockInitialValues({'lockEnabled': lock});
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(service),
        reminderClockProvider.overrideWithValue(() => now),
        reminderLanguageProvider.overrideWithValue(() => lang),
      ],
    );
    addTearDown(c.dispose);
    await c.read(settingsProvider.future);
    await c
        .read(medicinesRepositoryProvider)
        .add(
          MedicinesCompanion.insert(
            name: 'Metformin',
            dose: const Value('500 mg'),
            timesOfDay: ['20:00'],
            startDate: DateTime(2024, 1, 1),
          ),
        );
    await c
        .read(appointmentsRepositoryProvider)
        .add(
          AppointmentsCompanion.insert(
            title: 'Cardiology',
            scheduledAt: DateTime(2024, 6, 20, 10),
          ),
        );
    return c;
  }

  test('lock off: notifications name the medicine and appointment', () async {
    final c = await container(lock: false);
    await c.read(remindersSyncProvider).resyncAll(now);
    expect(
      service.texts,
      contains(('Time for your medicine', 'Metformin - 500 mg')),
    );
    expect(service.texts, contains(('Upcoming appointment', 'Cardiology')));
  });

  test('lock on: notifications are generic', () async {
    final c = await container(lock: true);
    await c.read(remindersSyncProvider).resyncAll(now);
    expect(service.texts, isNotEmpty);
    expect(
      service.texts,
      contains(('Time for your medicine', 'Open Muied to see which one')),
    );
    expect(
      service.texts,
      contains(('Upcoming appointment', 'Open Muied for the details')),
    );
    final all = service.texts.expand((t) => [t.$1, t.$2]).join(' ');
    expect(all, isNot(contains('Metformin')));
    expect(all, isNot(contains('Cardiology')));
  });

  test('lock on in Arabic: «حان وقت دوائك» without the name', () async {
    final c = await container(lock: true, lang: 'ar');
    await c.read(remindersSyncProvider).resyncAll(now);
    expect(
      service.texts,
      contains(('حان وقت دوائك', 'افتح مُعِدّ لمعرفة الدواء')),
    );
  });

  test('turning the lock on reschedules with generic text', () async {
    final c = await container(lock: false);
    addTearDown(resyncOnLockChange(c));
    await c.read(remindersSyncProvider).resyncAll(now);
    expect(service.texts.map((t) => t.$2), contains('Metformin - 500 mg'));
    await c.read(settingsProvider.notifier).setLockEnabled(true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(
      service.texts.map((t) => t.$2),
      isNot(contains('Metformin - 500 mg')),
    );
    expect(
      service.texts.map((t) => t.$2),
      contains('Open Muied to see which one'),
    );
  });
}
