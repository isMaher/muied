import 'package:flutter/foundation.dart';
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
    int? budget,
  }) : budget = budget ?? defaultReminderBudget();

  final MedicinesRepository medicines;
  final AppointmentsRepository appointments;
  final NotificationService service;
  final String Function() languageCode;

  /// Most notifications kept pending at once (see [planReminders]).
  final int budget;

  /// Cancels everything and reschedules from the database.
  Future<void> resyncAll(DateTime now) async {
    final s = RemindersStrings.byCode(languageCode());
    await service.cancelAll();
    final plan = planReminders(
      medicines: await medicines.watchActive(now).first,
      appointments: await appointments.watchUpcoming(now).first,
      now: now,
      budget: budget,
    );
    for (final r in plan) {
      final m = r.medicine;
      await service.schedule(
        r.id,
        m != null ? s.notifDoseTitle : s.notifAppointmentTitle,
        m != null ? s.notifDoseBody(m.name, m.dose) : r.appointment!.title,
        r.at,
        payload: r.payload,
        daily: r.daily,
      );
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

/// Pending-notification budget for the current platform.
int defaultReminderBudget() => defaultTargetPlatform == TargetPlatform.iOS
    ? iosReminderBudget
    : androidReminderBudget;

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
