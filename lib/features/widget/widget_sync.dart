import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../../app/router.dart';
import '../../app/settings.dart';
import '../../core/time/now.dart';
import '../reminders/data/medicines_repository.dart';
import 'widget_data.dart';
import '../reminders/reminder_notifications.dart';

/// Android provider class of the next-dose widget.
const nextDoseWidgetProvider = 'io.github.ismaher.mouid.NextDoseWidgetProvider';

/// Screen to open for a widget tap (`muied://sos`, `muied://reminders`).
String? routeForWidgetUri(Uri uri) => switch (uri.host) {
  'sos' => '/more/sos',
  'reminders' => '/reminders',
  _ => null,
};

/// Keeps the home-screen widget in step with the reminders: after each
/// resync, when a dose is marked taken or skipped, and when the app language
/// or lock changes. Android only; elsewhere it does nothing.
class WidgetSync {
  WidgetSync._(this._container);

  final ProviderContainer _container;
  static WidgetSync? _instance;

  /// Called when a reminders resync completes. No-op until [attach].
  static Future<void> notify(DateTime now) =>
      _instance?.refresh(now) ?? Future.value();

  /// Starts syncing and routes widget taps. Call once from `main`.
  static void attach(ProviderContainer container) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final sync = _instance = WidgetSync._(container);
    unawaited(sync._listen());
  }

  Future<void> _listen() async {
    final c = _container;
    try {
      await c.read(settingsProvider.future);
    } catch (_) {
      // Unreadable settings: defaults apply.
    }
    c.listen<(bool, Object?)>(
      settingsProvider.select(
        (s) => (s.value?.lockEnabled ?? false, s.value?.locale),
      ),
      (prev, next) => _refreshNow(),
    );
    // Taken, skipped or undone from any screen or a notification action.
    // Follows the repository so the watch survives a restore or a delete
    // all, which reopen the database.
    final clock = c.read(clockProvider);
    StreamSubscription<Object?>? doses;
    c.listen<MedicinesRepository>(
      medicinesRepositoryProvider,
      (_, repo) {
        unawaited(doses?.cancel());
        doses = repo
            .watchDosesForDay(clock())
            .skip(1)
            .listen((_) => _refreshNow(), onError: (Object _) {});
      },
      fireImmediately: true,
    );
    HomeWidget.launches(routeForWidgetUri).listen(
      (route) => c.read(routerProvider).go(route),
      onError: (Object _) {},
    );
  }

  void _refreshNow() => unawaited(refresh(_container.read(clockProvider)()));

  Future<void> refresh(DateTime now) async {
    try {
      final c = _container;
      final repo = c.read(medicinesRepositoryProvider);
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final data = buildWidgetData(
        medicines: await repo.watchActive(now).first,
        logs: [
          ...await repo.watchDosesForDay(yesterday).first,
          ...await repo.watchDosesForDay(now).first,
          ...await repo.watchDosesForDay(tomorrow).first,
        ],
        now: now,
        locked: c.read(settingsProvider).value?.lockEnabled ?? false,
        languageCode: c.read(reminderLanguageProvider)(),
      );
      for (final e in data.toStorage().entries) {
        await HomeWidget.saveWidgetData<Object>(e.key, e.value);
      }
      await HomeWidget.updateWidget(
        qualifiedAndroidName: nextDoseWidgetProvider,
      );
      await HomeWidget.scheduleWidgetUpdates(
        data.updateTimes(now),
        qualifiedAndroidName: nextDoseWidgetProvider,
      );
    } catch (e) {
      // The widget is a convenience; never let it break reminders.
      debugPrint('Widget sync failed: $e');
    }
  }
}
