import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../app/settings.dart';
import '../../core/notifications/notification_service.dart';
import 'data/medicines_repository.dart';
import 'reminder_notifications.dart';

/// Screen to open for a tapped notification, or null when unknown.
String? routeForNotificationPayload(String? payload) {
  if (payload == null) return null;
  if (parseDosePayload(payload) != null) return '/reminders';
  final p = payload.split('|');
  if (p.length == 2 && p[0] == 'appointment') {
    final id = int.tryParse(p[1]);
    if (id != null) return '/reminders/appointment/$id';
  }
  return null;
}

/// Handles a notification response in the running app: "Taken" logs the
/// dose, "Snooze" reschedules it; a tap on the notification opens the
/// matching screen through [go].
Future<void> dispatchNotificationResponse(
  NotificationResponse response, {
  required MedicinesRepository repo,
  required void Function(String location) go,
  NotificationService? service,
  String Function()? languageCode,
  DateTime Function()? clock,
  bool Function()? hideNames,
}) async {
  if (response.actionId == takenActionId ||
      response.actionId == snoozeActionId) {
    await handleNotificationResponse(
      response,
      repo,
      service: service,
      languageCode: languageCode,
      clock: clock,
      hideNames: hideNames,
    );
    return;
  }
  if (response.notificationResponseType !=
      NotificationResponseType.selectedNotification) {
    return;
  }
  final route = routeForNotificationPayload(response.payload);
  if (route != null) go(route);
}

/// Shared by warm taps (plugin callback) and cold launches (launch details).
final notificationResponseHandlerProvider =
    Provider<Future<void> Function(NotificationResponse)>(
      (ref) =>
          (r) => dispatchNotificationResponse(
            r,
            repo: ref.read(medicinesRepositoryProvider),
            go: (location) => ref.read(routerProvider).go(location),
            service: ref.read(notificationServiceProvider),
            languageCode: ref.read(reminderLanguageProvider),
            hideNames: () =>
                ref.read(settingsProvider).value?.lockEnabled ?? false,
          ),
    );
