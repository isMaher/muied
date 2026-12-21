import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/settings.dart';
import '../../core/db/database.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/notifications/schedule.dart';
import '../../l10n/l10n.dart';
import 'data/medicines_repository.dart';
import 'notification_routes.dart';
import 'reminders_text.dart';

/// Channel names and dose action labels of reminder notifications.
NotificationTexts reminderNotificationTexts(String languageCode) {
  final s = l10nFor(languageCode);
  return NotificationTexts(
    channelDoses: s.remindersChannelDoses,
    channelAppointments: s.remindersChannelAppointments,
    taken: s.remindersTaken,
    snooze: s.remindersSnooze,
  );
}

/// Handles the dose actions. "Taken" logs the dose (idempotent) and cancels
/// its pending follow-up and snooze. "Snooze" shows the same reminder again
/// [snoozeDelay] later, with the same payload; while the app lock is on
/// ([hideNames], by default the saved lock setting) its text is generic.
Future<void> handleNotificationResponse(
  NotificationResponse response,
  MedicinesRepository repo, {
  NotificationService? service,
  String Function()? languageCode,
  DateTime Function()? clock,
  bool Function()? hideNames,
}) async {
  final action = response.actionId;
  if (action != takenActionId && action != snoozeActionId) return;
  final at = (clock ?? DateTime.now)();
  final dose = parseDosePayload(response.payload, now: at);
  if (dose == null) return;
  if (action == takenActionId) {
    final low = await repo.markTaken(dose.medicineId, dose.scheduled, at);
    if (service != null) {
      await cancelDoseExtras(service, dose.medicineId, dose.scheduled, now: at);
      if (low != null) {
        await notifyRunningLow(
          service,
          low,
          languageCode: (languageCode ?? _systemLanguage)(),
          hideNames: hideNames != null
              ? hideNames()
              : await _savedLockEnabled(),
        );
      }
    }
    return;
  }
  if (service == null) return;
  final m = await repo.byId(dose.medicineId);
  if (m == null || !m.active) return;
  final s = l10nFor((languageCode ?? _systemLanguage)());
  final private = hideNames != null ? hideNames() : await _savedLockEnabled();
  await service.schedule(
    snoozeNotificationId(m.id),
    s.remindersNotifDoseTitle,
    private
        ? s.remindersNotifDoseBodyPrivate
        : s.remindersNotifDoseBody(m.name, m.dose),
    at.add(snoozeDelay),
    payload: response.payload,
  );
}

String _systemLanguage() => PlatformDispatcher.instance.locale.languageCode;

/// The app lock saved by the settings ('lockEnabled', see [AppSettings]).
/// For isolates without providers; on doubt, hide the names.
Future<bool> _savedLockEnabled() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs.getBool('lockEnabled') ?? false;
  } catch (_) {
    return true;
  }
}

/// Runs in a background isolate when a dose action is tapped with the app
/// closed.
@pragma('vm:entry-point')
Future<void> notificationBackgroundHandler(
  NotificationResponse response,
) async {
  DartPluginRegistrant.ensureInitialized();
  final lang = await _savedLanguage();
  final service = LocalNotificationService(
    texts: reminderNotificationTexts,
    backgroundHandler: notificationBackgroundHandler,
    languageCode: () => lang,
  );
  final db = AppDatabase();
  try {
    await service.init();
    await handleNotificationResponse(
      response,
      MedicinesRepository(db),
      service: service,
      languageCode: () => lang,
    );
  } finally {
    await db.close();
  }
}

/// The app language saved by the settings ('locale', see [AppSettings]),
/// or the system language. For isolates without providers.
Future<String> _savedLanguage() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs.getString('locale') ?? _systemLanguage();
  } catch (_) {
    return _systemLanguage();
  }
}

final Provider<NotificationService> notificationServiceProvider =
    Provider<NotificationService>(
      (ref) => LocalNotificationService(
        texts: reminderNotificationTexts,
        backgroundHandler: notificationBackgroundHandler,
        onResponse: (r) => ref.read(notificationResponseHandlerProvider)(r),
        languageCode: () => ref.read(reminderLanguageProvider)(),
      ),
    );

/// Language of notification text: the language chosen in the app, or the
/// system language when the app follows the system. Override in tests.
final reminderLanguageProvider = Provider<String Function()>(
  (ref) =>
      () =>
          (ref.read(settingsProvider).value?.locale ??
                  PlatformDispatcher.instance.locale)
              .languageCode,
);
