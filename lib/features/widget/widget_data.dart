import 'dart:convert';

import '../../core/db/database.dart';

/// Strings shown on the home-screen widget (en + ar). The widget follows the
/// app language, which may differ from the phone language, so the app sends
/// these texts instead of relying on Android resources alone.
class WidgetStrings {
  const WidgetStrings._(this._ar);

  final bool _ar;

  static WidgetStrings byCode(String code) => WidgetStrings._(code == 'ar');

  String _t(String en, String ar) => _ar ? ar : en;

  bool get rtl => _ar;
  String get header => _t('Next dose', 'الجرعة التالية');
  String get sos => _t('SOS', 'طوارئ');
  String get empty => _t('No doses left today', 'لا جرعات متبقية اليوم');
  String get stale => _t('Open the app to update', 'افتح التطبيق للتحديث');
  String nextDoseAt(String time) =>
      _t('Next dose at $time', 'الجرعة التالية الساعة $time');
  String get separator => _t(', ', '، ');
}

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

/// Everything the widget needs. The native side picks the first entry still
/// ahead of the clock on the current day, so the widget stays right between
/// app launches; [validUntil] marks when the data runs out.
class WidgetData {
  const WidgetData({
    required this.entries,
    required this.strings,
    required this.validUntil,
  });

  /// Remaining doses today and all of tomorrow's, in time order.
  final List<WidgetDoseEntry> entries;
  final WidgetStrings strings;
  final DateTime validUntil;

  /// The entry the widget shows at [now], or null for "no doses left today".
  /// Mirrors `NextDoseWidgetProvider.pick` on Android.
  WidgetDoseEntry? entryAt(DateTime now) {
    for (final e in entries) {
      if (!e.at.isAfter(now)) continue;
      if (e.at.year != now.year ||
          e.at.month != now.month ||
          e.at.day != now.day) {
        return null;
      }
      return e;
    }
    return null;
  }

  /// Key/value pairs saved for the native widget.
  Map<String, Object> toStorage() => {
    'doses': jsonEncode([for (final e in entries) e.toJson()]),
    'valid_until': validUntil.millisecondsSinceEpoch,
    'header': strings.header,
    'empty': strings.empty,
    'stale': strings.stale,
    'sos': strings.sos,
    'rtl': strings.rtl,
  };

  /// When the widget must redraw: each dose time and each midnight.
  List<DateTime> updateTimes(DateTime now) {
    final out = <DateTime>{
      for (final e in entries)
        if (e.at.isAfter(now)) e.at,
      DateTime(now.year, now.month, now.day + 1),
      validUntil,
    }.toList()..sort();
    return out;
  }
}

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Builds the widget data for today and tomorrow. Same rules as the home
/// screen's next dose (active medicines, inside start..end, future times),
/// minus doses already marked taken or skipped. With [locked], medicine names
/// are left out so the home screen shows nothing private.
WidgetData buildWidgetData({
  required List<Medicine> medicines,
  required List<DoseLog> logs,
  required DateTime now,
  required bool locked,
  required String languageCode,
}) {
  final s = WidgetStrings.byCode(languageCode);
  final logged = {
    for (final l in logs)
      if (l.takenAt != null || l.skippedAt != null)
        '${l.medicineId}@${l.scheduledAt.millisecondsSinceEpoch}',
  };
  final byTime = <DateTime, List<String>>{};
  for (final m in medicines) {
    if (!m.active || m.timesOfDay.isEmpty) continue;
    final startDay = DateTime(
      m.startDate.year,
      m.startDate.month,
      m.startDate.day,
    );
    final endDay = m.endDate == null
        ? null
        : DateTime(m.endDate!.year, m.endDate!.month, m.endDate!.day);
    for (var offset = 0; offset < 2; offset++) {
      final day = DateTime(now.year, now.month, now.day + offset);
      if (day.isBefore(startDay)) continue;
      if (endDay != null && day.isAfter(endDay)) continue;
      for (final hhmm in m.timesOfDay) {
        final parts = hhmm.split(':');
        if (parts.length != 2) continue;
        final h = int.tryParse(parts[0]);
        final min = int.tryParse(parts[1]);
        if (h == null || min == null) continue;
        final t = DateTime(day.year, day.month, day.day, h, min);
        if (!t.isAfter(now)) continue;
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
                primary: s.nextDoseAt(_hhmm(t)),
                secondary: '',
              )
            : WidgetDoseEntry(
                at: t,
                primary: byTime[t]!.join(s.separator),
                secondary: _hhmm(t),
              ),
    ],
  );
}
