import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/notifications/schedule.dart';
import 'data/appointments_repository.dart';
import 'data/medicines_repository.dart';
import 'reminders_strings.dart';

class RemindersSync {
  RemindersSync({
    required this.medicines,
    required this.appointments,
    required this.service,
    required this.languageCode,
  });

  final MedicinesRepository medicines;
  final AppointmentsRepository appointments;
  final NotificationService service;
  final String Function() languageCode;

  /// Cancels everything and reschedules from the database.
  Future<void> resyncAll(DateTime now) async {
    final s = RemindersStrings.byCode(languageCode());
    await service.cancelAll();
    final meds = await medicines.watchActive(now).first;
    for (final m in meds) {
      final times = nextDoseTimes(m, now);
      for (var i = 0; i < times.length; i++) {
        await service.schedule(
          medicineNotificationId(m.id, i),
          s.notifDoseTitle,
          s.notifDoseBody(m.name, m.dose),
          times[i],
          payload: dosePayload(m.id, times[i]),
        );
      }
    }
    final appts = await appointments.watchUpcoming(now).first;
    for (final a in appts) {
      final alerts = appointmentAlerts(a, now);
      for (var i = 0; i < alerts.length; i++) {
        await service.schedule(
          appointmentNotificationId(a.id, i),
          s.notifAppointmentTitle,
          a.title,
          alerts[i],
          payload: 'appointment|${a.id}',
        );
      }
    }
  }
}

/// Clock used by the reminders feature; override in tests.
final reminderClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Language for notification text; override in tests.
final reminderLanguageProvider = Provider<String Function()>(
  (ref) =>
      () => PlatformDispatcher.instance.locale.languageCode,
);

final remindersSyncProvider = Provider<RemindersSync>(
  (ref) => RemindersSync(
    medicines: ref.watch(medicinesRepositoryProvider),
    appointments: ref.watch(appointmentsRepositoryProvider),
    service: ref.watch(notificationServiceProvider),
    languageCode: ref.watch(reminderLanguageProvider),
  ),
);

/// Startup hook: init notifications, ask permission, reschedule everything.
/// Returns whether notifications are permitted.
Future<bool> initReminders(ProviderContainer container) async {
  final service = container.read(notificationServiceProvider);
  await service.init();
  final granted = await service.requestPermission();
  await container
      .read(remindersSyncProvider)
      .resyncAll(container.read(reminderClockProvider)());
  return granted;
}
