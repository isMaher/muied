import 'dart:developer' as developer;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../db/database.dart';
import '../../l10n/app_localizations.dart';
import 'notification_routes.dart';
import 'schedule.dart';
import 'timezone_fallback.dart';
import '../../features/reminders/data/medicines_repository.dart';
import '../../app/settings.dart';
import '../../features/reminders/reminders_strings.dart';

export 'schedule.dart' show dosePayload, dailyDosePayload, parseDosePayload;

abstract class NotificationService {
  Future<void> init();
  Future<bool> requestPermission();

  /// Schedules one notification at [at]. With [daily] it repeats every day
  /// at the time of day of [at] until cancelled.
  Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime at, {
    String? payload,
    bool daily = false,
  });
  Future<void> cancel(int id);
  Future<void> cancelAll();

  /// Shows a notification now. Shown notifications are not pending, so a
  /// resync leaves them alone.
  Future<void> show(int id, String title, String body);

  /// Notifications waiting to fire. Called at the start of each resync.
  Future<List<PendingNotificationRequest>> pending();

  /// Re-reads the device timezone; true when it changed since last read.
  Future<bool> refreshTimezone();

  /// The notification response that launched the app from a killed state,
  /// or null. The plugin callback does not fire for that tap.
  Future<NotificationResponse?> launchResponse();
}

const takenActionId = 'taken';
const snoozeActionId = 'snooze';

/// iOS category of dose notifications; it carries the Taken and Snooze
/// actions (iOS shows only actions registered on a category).
const doseCategoryId = 'dose';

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
  final s = RemindersStrings.byCode((languageCode ?? _systemLanguage)());
  final private = hideNames != null ? hideNames() : await _savedLockEnabled();
  await service.schedule(
    snoozeNotificationId(m.id),
    s.notifDoseTitle,
    private ? s.notifDoseBodyPrivate : s.notifDoseBody(m.name, m.dose),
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

/// Id of the "running low" notification of a medicine: one per medicine, in
/// the range no reminder uses (see schedule.dart), so it never replaces one.
int refillNotificationId(int medicineId) => 500000 + medicineId % 500000;

/// Shows "Running low: NAME, N left" once [m] has dropped to its refill
/// threshold. While the app lock is on ([hideNames]) the text is generic.
Future<void> notifyRunningLow(
  NotificationService service,
  Medicine m, {
  required String languageCode,
  required bool hideNames,
}) async {
  final l = lookupAppLocalizations(Locale(languageCode == 'ar' ? 'ar' : 'en'));
  await service.show(
    refillNotificationId(m.id),
    l.refillSoon,
    hideNames
        ? l.refillNotifBodyPrivate
        : l.refillNotifBody(m.name, m.pillsLeft ?? 0),
  );
}

/// True for a pending snooze of the medicine named in its own [payload].
/// Resync keeps these: they are not part of the plan.
bool isSnoozeOf(int id, String? payload) {
  final dose = parseDosePayload(payload);
  return dose != null && id == snoozeNotificationId(dose.medicineId);
}

/// Cancels the pending follow-up and snooze of one dose, after it was
/// logged as taken or skipped.
Future<void> cancelDoseExtras(
  NotificationService service,
  int medicineId,
  DateTime scheduled, {
  DateTime? now,
}) async {
  for (final p in await service.pending()) {
    if (!isFollowUpNotificationId(p.id) && !isSnoozeNotificationId(p.id)) {
      continue;
    }
    final dose = parseDosePayload(p.payload, now: now);
    if (dose == null) continue;
    if (dose.medicineId == medicineId && dose.scheduled == scheduled) {
      await service.cancel(p.id);
    }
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
  final service = LocalNotificationService(languageCode: () => lang);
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

class LocalNotificationService implements NotificationService {
  LocalNotificationService({this.onResponse, String Function()? languageCode})
    : _languageCode = languageCode ?? _systemLanguage;

  /// Language of the channel name and the dose actions.
  final String Function() _languageCode;

  /// Foreground notification taps and actions.
  final Future<void> Function(NotificationResponse response)? onResponse;

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _init;
  String? _initLanguage;

  /// Initializes once, and again when the language changed: the iOS action
  /// labels are registered with the category at initialization.
  @override
  Future<void> init() async {
    final lang = _languageCode();
    if (_init != null && _initLanguage != lang) {
      final previous = _init!;
      _init = previous.then((_) => _initializePlugin(lang));
    }
    _initLanguage = lang;
    return _init ??= _initialize(lang);
  }

  Future<void> _initialize(String lang) async {
    tzdata.initializeTimeZones();
    await refreshTimezone();
    await _initializePlugin(lang);
  }

  Future<void> _initializePlugin(String lang) async {
    final s = RemindersStrings.byCode(lang);
    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: [
            DarwinNotificationCategory(
              doseCategoryId,
              actions: [
                DarwinNotificationAction.plain(takenActionId, s.taken),
                DarwinNotificationAction.plain(snoozeActionId, s.snooze),
              ],
            ),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: (r) => onResponse?.call(r),
      onDidReceiveBackgroundNotificationResponse: notificationBackgroundHandler,
    );
  }

  /// Points tz.local at the device zone. When the zone name cannot be read
  /// or is unknown, uses a zone matching the device's UTC offset instead of
  /// UTC (which would shift every reminder by 3 hours in Saudi Arabia).
  /// Returns true when the zone changed.
  @override
  Future<bool> refreshTimezone() async {
    final before = tz.local.name;
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e, st) {
      final loc = locationForOffset(DateTime.now().timeZoneOffset);
      tz.setLocalLocation(loc);
      developer.log(
        'Could not resolve the device timezone; using ${loc.name}',
        name: 'muied.notifications',
        error: e,
        stackTrace: st,
      );
      debugPrint('Muied: timezone fallback to ${loc.name} ($e)');
    }
    return tz.local.name != before;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> requestPermission() async {
    final android = _android;
    if (android != null) {
      final granted = await android.requestNotificationsPermission() ?? true;
      final exactOk = await android.canScheduleExactNotifications() ?? false;
      if (!exactOk) {
        final prefs = await SharedPreferences.getInstance();
        if (!(prefs.getBool('exactAlarmAsked') ?? false)) {
          await prefs.setBool('exactAlarmAsked', true);
          await android.requestExactAlarmsPermission();
        }
      }
      return granted;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        false;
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
    if (!at.isAfter(DateTime.now())) return;
    final isDose = parseDosePayload(payload) != null;
    final lang = _languageCode();
    final exact = _exact ??=
        await _android?.canScheduleExactNotifications() ?? true;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          isDose ? 'doses' : 'appointments',
          isDose
              ? RemindersStrings.byCode(lang).channelDoses
              : RemindersStrings.byCode(lang).channelAppointments,
          importance: Importance.high,
          priority: Priority.high,
          actions: isDose
              ? [
                  AndroidNotificationAction(
                    takenActionId,
                    RemindersStrings.byCode(lang).taken,
                  ),
                  AndroidNotificationAction(
                    snoozeActionId,
                    RemindersStrings.byCode(lang).snooze,
                  ),
                ]
              : null,
        ),
        iOS: DarwinNotificationDetails(
          categoryIdentifier: isDose ? doseCategoryId : null,
        ),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
      matchDateTimeComponents: daily ? DateTimeComponents.time : null,
    );
  }

  @override
  Future<void> show(int id, String title, String body) async {
    final s = RemindersStrings.byCode(_languageCode());
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'doses',
          s.channelDoses,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  @override
  Future<NotificationResponse?> launchResponse() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse;
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  /// Also forgets the exact-alarm permission, so each resync re-reads it
  /// and a change in settings is picked up.
  @override
  Future<List<PendingNotificationRequest>> pending() {
    _exact = null;
    return _plugin.pendingNotificationRequests();
  }

  /// Exact-alarm permission, read once per resync: every resync starts with
  /// [pending], which clears it so a change in settings is picked up.
  bool? _exact;

  @override
  Future<void> cancelAll() {
    _exact = null;
    return _plugin.cancelAll();
  }
}

final Provider<NotificationService> notificationServiceProvider =
    Provider<NotificationService>(
      (ref) => LocalNotificationService(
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
