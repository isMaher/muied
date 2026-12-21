import '../../core/db/database.dart';
import '../../core/notifications/schedule.dart';
import '../../l10n/l10n.dart';

// Arabic uses Western digits, the same as intl's `ar` dates and times.

/// "2h 13m left" / "متبقٍ 2س 13د".
String durationLeft(Duration d, AppLocalizations s) {
  final total = d.inMinutes < 0 ? 0 : d.inMinutes;
  final h = total ~/ 60;
  final m = total % 60;
  if (h == 0) return s.countdownLeftM(m);
  return m == 0 ? s.countdownLeftH(h) : s.countdownLeftHm(h, m);
}

/// "3 times left" / "3 مرات متبقية".
String timesLeft(int n, AppLocalizations s) => s.countdownTimesLeft(n);

/// "today", "tomorrow", "in 2 days" / "بعد يومين".
String inDays(int n, AppLocalizations s) => s.countdownInDays(n);

/// Chip label for an appointment; null when it is in the past.
String? appointmentChip(Appointment a, DateTime now, AppLocalizations s) {
  final at = a.scheduledAt;
  if (!at.isAfter(now)) return null;
  final days = DateTime(
    at.year,
    at.month,
    at.day,
  ).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days == 0) return durationLeft(at.difference(now), s);
  return inDays(days, s);
}

/// Next time something is due; null when nothing is upcoming.
DateTime? nextDue(Medicine m, DateTime now) =>
    nextDoseTimes(m, now, days: 30).firstOrNull;
