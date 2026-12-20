import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/providers.dart';
import '../../core/notifications/notification_routes.dart';
import '../../app/settings.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/notifications/schedule.dart';
import 'data/appointments_repository.dart';
import 'data/medicines_repository.dart';
import 'reminders_strings.dart';
import '../widget/widget_sync.dart';

export '../../core/notifications/notification_service.dart'
    show reminderLanguageProvider;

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

  /// Cancels everything and reschedules from the database.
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
    final s = RemindersStrings.byCode(languageCode());
    final private = hideNames();
    await service.cancelAll();
    final plan = planReminders(
      medicines: await medicines.watchActive(now).first,
      appointments: await appointments.watchUpcoming(now).first,
      now: now,
      budget: budget,
    );
    for (final r in plan) {
      final m = r.medicine;
      final body = private
          ? (m != null ? s.notifDoseBodyPrivate : s.notifAppointmentBodyPrivate)
          : (m != null
                ? s.notifDoseBody(m.name, m.dose)
                : r.appointment!.title);
      await service.schedule(
        r.id,
        m != null ? s.notifDoseTitle : s.notifAppointmentTitle,
        body,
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
