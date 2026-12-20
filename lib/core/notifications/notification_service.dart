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

  /// Re-reads the device timezone; true when it changed since last read.
  Future<bool> refreshTimezone();

  /// The notification response that launched the app from a killed state,
  /// or null. The plugin callback does not fire for that tap.
  Future<NotificationResponse?> launchResponse();
}

const takenActionId = 'taken';

/// Logs a dose when the "Taken" action was pressed. Idempotent.
Future<void> handleNotificationResponse(
  NotificationResponse response,
  MedicinesRepository repo, {
  DateTime Function()? clock,
}) async {
  if (response.actionId != takenActionId) return;
  final at = (clock ?? DateTime.now)();
  final dose = parseDosePayload(response.payload, now: at);
  if (dose == null) return;
  await repo.markTaken(dose.medicineId, dose.scheduled, at);
}

/// Runs in a background isolate when "Taken" is tapped with the app closed.
@pragma('vm:entry-point')
Future<void> notificationBackgroundHandler(
  NotificationResponse response,
) async {
  DartPluginRegistrant.ensureInitialized();
  final db = AppDatabase();
  try {
    await handleNotificationResponse(response, MedicinesRepository(db));
  } finally {
    await db.close();
  }
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService({this.onResponse, String Function()? languageCode})
    : _languageCode = languageCode ?? _systemLanguage;

  static String _systemLanguage() =>
      PlatformDispatcher.instance.locale.languageCode;

  /// Language of the channel name and the "Taken" action.
  final String Function() _languageCode;

  /// Foreground notification taps and actions.
  final Future<void> Function(NotificationResponse response)? onResponse;

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _init;

  @override
  Future<void> init() => _init ??= _initialize();

  Future<void> _initialize() async {
    tzdata.initializeTimeZones();
    await refreshTimezone();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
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
                ]
              : null,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
      matchDateTimeComponents: daily ? DateTimeComponents.time : null,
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

  /// Exact-alarm permission, read once per resync: every resync starts with
  /// [cancelAll], which clears it so a change in settings is picked up.
  bool? _exact;

  @override
  Future<void> cancelAll() {
    _exact = null;
    return _plugin.cancelAll();
  }
}

final notificationServiceProvider = Provider<NotificationService>(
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
