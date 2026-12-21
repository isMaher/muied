import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/notifications/schedule.dart';
import '../../l10n/l10n.dart';
import '../widget/widget_sync.dart';
import 'data/appointments_repository.dart';
import 'data/medicines_repository.dart';
import 'notification_routes.dart';
import 'reminder_notifications.dart';
import 'reminders_text.dart';

export 'reminder_notifications.dart' show reminderLanguageProvider;

class RemindersSync {
  RemindersSync({
    required this.medicines,
    required this.appointments,
    required this.service,
    required this.languageCode,
    bool Function()? hideNames,
    int? budget,
  }) : hideNames = hideNames ?? _never,
       budget = budget ?? defaultReminderBudget();

  static bool _never() => false;

  final MedicinesRepository medicines;
  final AppointmentsRepository appointments;
  final NotificationService service;
  final String Function() languageCode;

  /// True while the app lock is on: notifications then show generic text
  /// without the medicine or appointment name.
  final bool Function() hideNames;

  /// Most notifications kept pending at once (see [planReminders]).
  final int budget;

  Future<void>? _running;
  Completer<void>? _queued;
  DateTime? _queuedNow;

  /// Reschedules everything from the database and cancels every pending
  /// notification that is no longer planned. Pending snoozes stay unless
  /// their dose has been logged meanwhile.
  ///
  /// Runs one at a time: a call made while a resync is running waits for it,
  /// and all such calls share one follow-up run with the latest [now]. Two
  /// overlapping runs would otherwise cancel each other's notifications.
  Future<void> resyncAll(DateTime now) {
    if (_running == null) return _running = _run(now);
    _queuedNow = now;
    return (_queued ??= Completer<void>()).future;
  }

  /// After the user saves a reminder: ask for notification (and, once,
  /// exact-alarm) permission, then resync. Asking here instead of at launch
  /// means the prompt comes with context; the OS shows the dialog only while
  /// the choice is still open.
  Future<void> afterReminderSaved(DateTime now) async {
    await service.requestPermission();
    await resyncAll(now);
  }

  /// Logs a dose as taken from the app. When that leaves the medicine at
  /// its refill threshold, shows the "running low" notification once.
  Future<void> markTaken(
    int medicineId,
    DateTime scheduled,
    DateTime takenAt,
  ) async {
    final low = await medicines.markTaken(medicineId, scheduled, takenAt);
    if (low == null) return;
    await service.init();
    await notifyRunningLow(
      service,
      low,
      languageCode: languageCode(),
      hideNames: hideNames(),
    );
  }

  Future<void> _run(DateTime now) async {
    try {
      await _resync(now);
      await WidgetSync.notify(now);
    } finally {
      final next = _queued;
      if (next == null) {
        _running = null;
      } else {
        _queued = null;
        _running = _run(_queuedNow!);
        next.complete(_running);
      }
    }
  }

  Future<void> _resync(DateTime now) async {
    final s = l10nFor(languageCode());
    final private = hideNames();
    await service.init();
    final pending = await service.pending();
    final logs = await medicines
        .watchDosesSince(DateTime(now.year, now.month, now.day - 1))
        .first;
    final logged = {
      for (final l in logs) _doseKey(l.medicineId, l.scheduledAt),
    };
    bool isLogged(int id, DateTime at) => logged.contains(_doseKey(id, at));
    final plan = planReminders(
      medicines: await medicines.watchActive(now).first,
      appointments: await appointments.watchUpcoming(now).first,
      now: now,
      budget: budget,
      isLogged: isLogged,
    );
    final planned = {for (final r in plan) r.id};
    for (final p in pending) {
      if (planned.contains(p.id)) continue;
      if (isSnoozeOf(p.id, p.payload)) {
        final dose = parseDosePayload(p.payload, now: now)!;
        if (!isLogged(dose.medicineId, dose.scheduled)) continue;
      }
      await service.cancel(p.id);
    }
    for (final r in plan) {
      final m = r.medicine;
      final body = private
          ? (m != null
                ? s.remindersNotifDoseBodyPrivate
                : s.remindersNotifAppointmentBodyPrivate)
          : (m != null
                ? s.remindersNotifDoseBody(m.name, m.dose)
                : r.appointment!.title);
      await service.schedule(
        r.id,
        m == null
            ? s.remindersNotifAppointmentTitle
            : r.followUp
            ? s.remindersNotifFollowUpTitle
            : s.remindersNotifDoseTitle,
        body,
        r.at,
        payload: r.payload,
        daily: r.daily,
      );
    }
  }
}

String _doseKey(int medicineId, DateTime at) =>
    '$medicineId|${at.millisecondsSinceEpoch}';

/// Clock used by the reminders feature; override in tests.
final reminderClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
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
    hideNames: () => ref.read(settingsProvider).value?.lockEnabled ?? false,
  ),
);

/// Startup hook: init notifications, reschedule everything, and open the
/// screen of the notification that launched the app, if any. Permission is
/// not asked here; see [RemindersSync.afterReminderSaved].
Future<void> initReminders(ProviderContainer container) async {
  final service = container.read(notificationServiceProvider);
  await service.init();
  // Notification text follows the app language, so wait for settings.
  try {
    await container.read(settingsProvider.future);
  } catch (_) {
    // Unreadable settings: the system language is used instead.
  }
  final launch = await service.launchResponse();
  if (launch != null) {
    await container.read(notificationResponseHandlerProvider)(launch);
  }
  await container
      .read(remindersSyncProvider)
      .resyncAll(container.read(reminderClockProvider)());
}

/// Resyncs whenever the app language changes, so already scheduled
/// notifications switch language too. Returns a function that stops it.
void Function() resyncOnLocaleChange(ProviderContainer container) {
  final sub = container.listen<Locale?>(
    settingsProvider.select((s) => s.value?.locale),
    (prev, next) {
      if (prev == next) return;
      container
          .read(remindersSyncProvider)
          .resyncAll(container.read(reminderClockProvider)());
    },
  );
  return sub.close;
}

/// Resyncs when the app lock is turned on or off, so pending notifications
/// switch between named and generic text. Returns a function that stops it.
void Function() resyncOnLockChange(ProviderContainer container) {
  final sub = container.listen<bool?>(
    settingsProvider.select((s) => s.value?.lockEnabled),
    (prev, next) {
      if (prev == null || prev == next) return;
      container
          .read(remindersSyncProvider)
          .resyncAll(container.read(reminderClockProvider)());
    },
  );
  return sub.close;
}

/// Resyncs each time the app returns to the foreground: tops up one-off
/// doses, follows a timezone change (travel) and uses an exact-alarm
/// permission granted in settings meanwhile. Dispose to stop.
AppLifecycleListener resyncOnResume(ProviderContainer container) =>
    AppLifecycleListener(
      onResume: () async {
        final service = container.read(notificationServiceProvider);
        await service.init();
        await service.refreshTimezone();
        await container
            .read(remindersSyncProvider)
            .resyncAll(container.read(reminderClockProvider)());
      },
    );

/// Resyncs when a dose is logged (taken or skipped, from any screen or a
/// notification action) or a log is undone, so the dose's follow-up and
/// snooze are cancelled, or the follow-up comes back. Returns a function
/// that stops it.
void Function() resyncOnDoseLog(ProviderContainer container) {
  final now = container.read(reminderClockProvider)();
  Set<String>? seen;
  final sub = container
      .read(medicinesRepositoryProvider)
      .watchDosesSince(DateTime(now.year, now.month, now.day - 1))
      .listen((logs) {
        final keys = {
          for (final l in logs) _doseKey(l.medicineId, l.scheduledAt),
        };
        final before = seen;
        seen = keys;
        if (before == null || setEquals(before, keys)) return;
        container
            .read(remindersSyncProvider)
            .resyncAll(container.read(reminderClockProvider)());
      });
  return sub.cancel;
}
