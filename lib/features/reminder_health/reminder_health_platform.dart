import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

/// The system screens the reminder check can open.
enum SettingTarget { notifications, exactAlarms, battery }

/// One reading of the phone settings that decide whether reminders fire.
/// A null flag means the check does not apply on this platform.
@immutable
class ReminderHealthSnapshot {
  const ReminderHealthSnapshot({
    this.notifications,
    this.exactAlarms,
    this.battery,
    this.nextAlarm,
    this.pendingCount = 0,
  });

  final bool? notifications;
  final bool? exactAlarms;

  /// True when battery optimisation does not limit the app.
  final bool? battery;
  final DateTime? nextAlarm;
  final int pendingCount;

  int get problems =>
      [notifications, exactAlarms, battery].where((v) => v == false).length;
}

/// Platform calls behind the reminder check, so widget tests use a fake.
abstract class ReminderHealthPlatform {
  Future<ReminderHealthSnapshot> check();
  Future<void> open(SettingTarget target);

  /// Schedules one notification [delay] from now.
  Future<void> sendTest({
    required String channelName,
    required String title,
    required String body,
    Duration delay = const Duration(seconds: 10),
  });
}

final reminderHealthPlatformProvider = Provider<ReminderHealthPlatform>(
  (ref) => DeviceReminderHealth(),
);

/// Notification id of the test reminder, far from medicine and appointment ids.
const testReminderId = 2147480000;

/// Earliest future time found in pending notification payloads.
/// Reads `dose|id|<ms>` (one-off) and `dose|id|HH:mm` (daily); other
/// payloads carry no time and are skipped.
DateTime? nextAlarmFrom(Iterable<String?> payloads, DateTime now) {
  DateTime? best;
  for (final p in payloads) {
    if (p == null || !p.startsWith('dose|')) continue;
    final parts = p.split('|');
    if (parts.length != 3) continue;
    final raw = parts[2];
    DateTime? at;
    if (raw.contains(':')) {
      final hm = raw.split(':');
      final h = hm.length == 2 ? int.tryParse(hm[0]) : null;
      final m = hm.length == 2 ? int.tryParse(hm[1]) : null;
      if (h == null || m == null || h > 23 || m > 59) continue;
      at = DateTime(now.year, now.month, now.day, h, m);
      if (!at.isAfter(now)) {
        at = DateTime(now.year, now.month, now.day + 1, h, m);
      }
    } else {
      final ms = int.tryParse(raw);
      if (ms == null) continue;
      at = DateTime.fromMillisecondsSinceEpoch(ms);
      if (!at.isAfter(now)) continue;
    }
    if (best == null || at.isBefore(best)) best = at;
  }
  return best;
}

/// The real implementation: flutter_local_notifications plus a small
/// MethodChannel (android SystemSettingsPlugin.kt).
class DeviceReminderHealth implements ReminderHealthPlatform {
  DeviceReminderHealth({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const _channel = MethodChannel('muied/system_settings');
  final DateTime Function() _clock;
  final _plugin = FlutterLocalNotificationsPlugin();

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _ios => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<T?> _invoke<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<ReminderHealthSnapshot> check() async {
    bool? notifications;
    bool? exact;
    bool? battery;
    if (_android) {
      final a = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      notifications = await a?.areNotificationsEnabled();
      final sdk = await _invoke<int>('sdkInt');
      if (sdk == null || sdk >= 31) {
        exact = await a?.canScheduleExactNotifications();
      }
      battery = await _invoke<bool>('isIgnoringBatteryOptimizations');
    } else if (_ios) {
      final i = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      notifications = (await i?.checkPermissions())?.isEnabled;
    }
    var pending = const <PendingNotificationRequest>[];
    try {
      pending = await _plugin.pendingNotificationRequests();
    } catch (_) {}
    final real = pending.where((p) => p.id != testReminderId);
    return ReminderHealthSnapshot(
      notifications: notifications,
      exactAlarms: exact,
      battery: battery,
      nextAlarm: nextAlarmFrom(real.map((p) => p.payload), _clock()),
      pendingCount: real.length,
    );
  }

  @override
  Future<void> open(SettingTarget target) async {
    if (_android) {
      await _invoke<bool>('open', {'target': target.name});
    } else if (_ios) {
      await launchUrl(Uri.parse('app-settings:'));
    }
  }

  @override
  Future<void> sendTest({
    required String channelName,
    required String title,
    required String body,
    Duration delay = const Duration(seconds: 10),
  }) async {
    var exact = true;
    if (_android) {
      exact =
          await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.canScheduleExactNotifications() ??
          true;
    }
    await _plugin.zonedSchedule(
      id: testReminderId,
      title: title,
      body: body,
      // UTC needs no time-zone database; the instant is the same.
      scheduledDate: tz.TZDateTime.now(tz.UTC).add(delay),
      notificationDetails: NotificationDetails(
        // Same channel as doses, so a muted channel shows up in the test.
        android: AndroidNotificationDetails(
          'doses',
          channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: 'test',
    );
  }
}
