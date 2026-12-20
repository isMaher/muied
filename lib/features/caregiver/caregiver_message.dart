import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/notifications/schedule.dart' show dosesOnDay, nextDoseTimes;
import '../history/adherence.dart';
import 'caregiver_strings.dart';

/// Formats a dose time, e.g. "20:00" or "8:00 PM".
typedef TimeLabel = String Function(DateTime t);

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

DateTime _midnight(DateTime t) => DateTime(t.year, t.month, t.day);

/// Builds the short plain-text status a user sends to a family member or
/// caregiver through the share sheet. Pure: no Flutter, no I/O.
///
/// Date formats need intl's symbols for [lang]; the app loads them through
/// its localization delegates, tests call `initializeDateFormatting`.
class CaregiverMessage {
  CaregiverMessage({required this.lang, TimeLabel? time})
    : _s = CaregiverStrings.byCode(lang),
      _time = time ?? _hhmm;

  final String lang;
  final CaregiverStrings _s;
  final TimeLabel _time;

  /// Most entries listed in a missed list; the rest become "and N more".
  static const maxMissed = 5;

  String _header(String when) => '${_s.appName} — $when:';

  /// Today's status: doses taken so far, missed slots and the next dose.
  String today({
    required List<Medicine> medicines,
    required List<DoseLog> logs,
    required DateTime now,
  }) {
    final local = now.toLocal();
    final today = _midnight(local);
    final summary = adherenceSummary(
      medicines: medicines,
      logs: logs,
      now: local,
      days: 1,
    );

    // Exact taken slots per medicine, by instant.
    final takenAt = <int, Set<int>>{};
    for (final l in logs) {
      if (l.takenAt == null) continue;
      takenAt
          .putIfAbsent(l.medicineId, () => <int>{})
          .add(l.scheduledAt.toLocal().millisecondsSinceEpoch);
    }
    bool isTaken(Medicine m, DateTime at) =>
        takenAt[m.id]?.contains(at.millisecondsSinceEpoch) ?? false;

    // Due slots with no matching log, capped by the medicine's untaken
    // count so a log moved by a schedule change still counts.
    final missed = <(DateTime, String)>[];
    for (final row in summary.medicines) {
      final m = row.medicine;
      final open = row.scheduled - row.taken;
      if (open <= 0) continue;
      final slots = dosesOnDay(
        m,
        today,
      ).where((s) => !s.isAfter(local) && !isTaken(m, s)).take(open);
      for (final s in slots) {
        missed.add((s, m.name));
      }
    }
    missed.sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      return c != 0 ? c : a.$2.toLowerCase().compareTo(b.$2.toLowerCase());
    });

    // Next untaken dose within two days; medicines at the same time share it.
    DateTime? nextAt;
    final nextNames = <String>[];
    for (final m in medicines) {
      final at = nextDoseTimes(
        m,
        local,
        days: 2,
      ).where((t) => !isTaken(m, t)).firstOrNull;
      if (at == null) continue;
      if (nextAt == null || at.isBefore(nextAt)) {
        nextAt = at;
        nextNames
          ..clear()
          ..add(m.name);
      } else if (at == nextAt) {
        nextNames.add(m.name);
      }
    }

    final out = <String>[_header(_dayLabel(local))];
    if (summary.scheduled == 0) {
      out.add(_s.nothingDueToday);
    } else if (summary.taken >= summary.scheduled) {
      out.add(_s.allTakenToday(summary.scheduled));
    } else {
      out.add(_s.takenOf(summary.taken, summary.scheduled));
    }
    if (missed.isNotEmpty) {
      out.add(
        _s.missed([
          for (final (at, name) in missed.take(maxMissed)) '$name ${_time(at)}',
        ], (missed.length - maxMissed).clamp(0, missed.length)),
      );
    }
    if (nextAt != null) {
      nextNames.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      final sep = _s.isArabic ? '، ' : ', ';
      out.add(
        _s.next(
          '${nextNames.join(sep)} ${_time(nextAt)}',
          tomorrow: _midnight(nextAt) != today,
        ),
      );
    }
    return out.join(' ');
  }

  /// The last 7 days: overall count and the medicines with missed doses.
  String week({
    required List<Medicine> medicines,
    required List<DoseLog> logs,
    required DateTime now,
  }) {
    final local = now.toLocal();
    final summary = adherenceSummary(
      medicines: medicines,
      logs: logs,
      now: local,
      days: 7,
    );
    final range = '${_short(summary.start)} – ${_short(local)}';
    final out = <String>[_header(range)];
    final due = summary.scheduled, taken = summary.taken;
    if (due == 0) {
      out.add(_s.nothingDueWeek);
    } else if (taken >= due) {
      out.add(_s.allTakenWeek(due));
    } else {
      out.add(_s.takenOfWeek(taken, due, (taken * 100 / due).round()));
    }
    final missed =
        [
          for (final m in summary.medicines)
            if (m.scheduled > m.taken) (m.medicine.name, m.scheduled - m.taken),
        ]..sort((a, b) {
          final c = b.$2.compareTo(a.$2);
          return c != 0 ? c : a.$1.toLowerCase().compareTo(b.$1.toLowerCase());
        });
    if (missed.isNotEmpty) {
      out.add(
        _s.missed([
          for (final (name, n) in missed.take(maxMissed))
            _s.missedCount(name, n),
        ], (missed.length - maxMissed).clamp(0, missed.length)),
      );
    }
    return out.join(' ');
  }

  // Day numbers stay in Western digits, like the counts, whatever digits
  // the locale's date symbols use.
  String _dayLabel(DateTime d) => _s.isArabic
      ? '${DateFormat('EEEE', lang).format(d)} ${d.day} '
            '${DateFormat('MMMM', lang).format(d)}'
      : '${DateFormat('EEE', lang).format(d)} ${d.day} '
            '${DateFormat('MMM', lang).format(d)}';

  String _short(DateTime d) => '${d.day} ${DateFormat('MMM', lang).format(d)}';
}
