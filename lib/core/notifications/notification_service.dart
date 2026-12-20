import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../db/database.dart';
import '../db/providers.dart';
import '../../features/reminders/data/medicines_repository.dart';
import '../../features/reminders/reminders_strings.dart';

abstract class NotificationService {
  Future<void> init();
  Future<bool> requestPermission();
  Future<void> schedule(
    int id,
    String title,
    String body,
    DateTime at, {
    String? payload,
  });
  Future<void> cancel(int id);
  Future<void> cancelAll();
}

const dosePayloadPrefix = 'dose|';
const takenActionId = 'taken';

String dosePayload(int medicineId, DateTime scheduled) =>
    '$dosePayloadPrefix$medicineId|${scheduled.millisecondsSinceEpoch}';

({int medicineId, DateTime scheduled})? parseDosePayload(String? payload) {
  if (payload == null || !payload.startsWith(dosePayloadPrefix)) return null;
  final p = payload.split('|');
  if (p.length != 3) return null;
  final id = int.tryParse(p[1]);
  final ms = int.tryParse(p[2]);
  if (id == null || ms == null) return null;
  return (medicineId: id, scheduled: DateTime.fromMillisecondsSinceEpoch(ms));
}

/// Logs a dose when the "Taken" action was pressed. Idempotent.
Future<void> handleNotificationResponse(
  NotificationResponse response,
  MedicinesRepository repo, {
  DateTime Function()? clock,
}) async {
  if (response.actionId != takenActionId) return;
  final dose = parseDosePayload(response.payload);
  if (dose == null) return;
  await repo.markTaken(
    dose.medicineId,
    dose.scheduled,
    (clock ?? DateTime.now)(),
  );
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
  LocalNotificationService({this.onResponse});

  /// Foreground notification taps and actions.
  final Future<void> Function(NotificationResponse response)? onResponse;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  @override
  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Falls back to UTC; times would be off, so keep the log visible.
      debugPrint('Muied: could not resolve the local timezone');
    }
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
    _ready = true;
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
  }) async {
    if (!at.isAfter(DateTime.now())) return;
    final isDose = parseDosePayload(payload) != null;
    final lang = PlatformDispatcher.instance.locale.languageCode;
    final exact = await _android?.canScheduleExactNotifications() ?? true;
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
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotificationService(
    onResponse: (r) =>
        handleNotificationResponse(r, ref.read(medicinesRepositoryProvider)),
  ),
);
