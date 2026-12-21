import 'dart:convert';

import '../../core/db/database.dart';
import '../../core/notifications/schedule.dart';
import '../../l10n/l10n.dart';

/// One dose time shown on the widget. Doses at the same minute share one
/// entry.
class WidgetDoseEntry {
  const WidgetDoseEntry({
    required this.at,
    required this.primary,
    required this.secondary,
  });

  final DateTime at;

  /// Medicine name(s), or "Next dose at 20:00" when the app lock is on.
  final String primary;

  /// The time, or empty when [primary] already holds it.
  final String secondary;

  Map<String, Object> toJson() => {
    'at': at.millisecondsSinceEpoch,
    'primary': primary,
    'secondary': secondary,
  };

  @override
  String toString() => 'WidgetDoseEntry($at, $primary, $secondary)';
}

/// Everything the widget needs. The native side picks the entry to show from
/// the clock, so the widget stays right between app launches; [validUntil]
/// marks when the data runs out.
class WidgetData {
  const WidgetData({
    required this.entries,
    required this.strings,
    required this.validUntil,
  });

  /// Unlogged doses still inside their [doseDueGrace] window, the rest of
  /// today's and all of tomorrow's, in time order.
  final List<WidgetDoseEntry> entries;

  /// Widget texts in the app language, which may differ from the phone
  /// language, so the app sends them instead of relying on Android
  /// resources alone.
  final AppLocalizations strings;
  final DateTime validUntil;

  /// The entry the widget shows at [now], or null for "no doses left today".
  /// Same rule as the home screen card: a dose stays shown (as due) for
  /// [doseDueGrace] after its time, until it is logged; otherwise the next
  /// dose today. Mirrors `NextDoseWidgetProvider.pick` on Android.
  WidgetDoseEntry? entryAt(DateTime now) {
    for (final e in entries) {
      if (!now.isBefore(e.at.add(doseDueGrace))) continue;
      if (e.at.isAfter(now) &&
          (e.at.year != now.year ||
              e.at.month != now.month ||
              e.at.day != now.day)) {
        return null;
      }
      return e;
    }
    return null;
  }

  /// Second line of [e] at [now]: "Due now · 15:00" once its time has come.
  /// Mirrors `NextDoseWidgetProvider.secondary` on Android.
  String secondaryAt(WidgetDoseEntry e, DateTime now) {
    if (e.at.isAfter(now)) return e.secondary;
    final due = strings.widgetDueNow;
    return e.secondary.isEmpty ? due : '$due · ${e.secondary}';
  }

  /// Key/value pairs saved for the native widget.
  Map<String, Object> toStorage() => {
    'doses': jsonEncode([for (final e in entries) e.toJson()]),
    'valid_until': validUntil.millisecondsSinceEpoch,
    'header': strings.widgetHeader,
    'empty': strings.widgetEmpty,
    'stale': strings.widgetStale,
    'sos': strings.widgetSos,
    'due': strings.widgetDueNow,
    'rtl': strings.localeName == 'ar',
  };

  /// When the widget must redraw: each dose time, each end of a due window
  /// and each midnight.
  List<DateTime> updateTimes(DateTime now) {
    final out = <DateTime>{
      for (final e in entries) ...[
        if (e.at.isAfter(now)) e.at,
        if (e.at.add(doseDueGrace).isAfter(now)) e.at.add(doseDueGrace),
      ],
      DateTime(now.year, now.month, now.day + 1),
      validUntil,
    }.toList()..sort();
    return out;
  }
}

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Builds the widget data for today and tomorrow. Same rules as the home
/// screen's next dose ([dosesOnDay], plus unlogged doses within
/// [doseDueGrace] of their time), minus doses already marked taken or
/// skipped. With [locked], medicine names are left out so the home screen
/// shows nothing private.
WidgetData buildWidgetData({
  required List<Medicine> medicines,
  required List<DoseLog> logs,
  required DateTime now,
  required bool locked,
  required String languageCode,
}) {
  final s = l10nFor(languageCode);
  final logged = {
    for (final l in logs)
      if (l.takenAt != null || l.skippedAt != null)
        '${l.medicineId}@${l.scheduledAt.millisecondsSinceEpoch}',
  };
  final byTime = <DateTime, List<String>>{};
  for (final m in medicines) {
    // Yesterday too, for a late-evening dose still due after midnight.
    for (var offset = -1; offset < 2; offset++) {
      final day = DateTime(now.year, now.month, now.day + offset);
      for (final t in dosesOnDay(m, day)) {
        if (!now.isBefore(t.add(doseDueGrace))) continue;
        if (logged.contains('${m.id}@${t.millisecondsSinceEpoch}')) continue;
        (byTime[t] ??= []).add(m.name);
      }
    }
  }
  final times = byTime.keys.toList()..sort();
  return WidgetData(
    strings: s,
    validUntil: DateTime(now.year, now.month, now.day + 2),
    entries: [
      for (final t in times)
        locked
            ? WidgetDoseEntry(
                at: t,
                primary: s.widgetNextDoseAt(_hhmm(t)),
                secondary: '',
              )
            : WidgetDoseEntry(
                at: t,
                primary: byTime[t]!.join(s.localeName == 'ar' ? '، ' : ', '),
                secondary: _hhmm(t),
              ),
    ],
  );
}
