import '../../core/db/database.dart';
import '../../core/notifications/schedule.dart';
import '../../core/text/ar_plural.dart';

// Arabic uses Western digits, the same as intl's `ar` dates and times.

/// "2h 13m left" / "متبقٍ 2س 13د".
String durationLeft(Duration d, bool ar) {
  final total = d.inMinutes < 0 ? 0 : d.inMinutes;
  final h = total ~/ 60;
  final m = total % 60;
  final parts = <String>[];
  if (ar) {
    if (h > 0) parts.add('$hس');
    if (m > 0 || h == 0) parts.add('$mد');
    return 'متبقٍ ${parts.join(' ')}';
  }
  if (h > 0) parts.add('${h}h');
  if (m > 0 || h == 0) parts.add('${m}m');
  return '${parts.join(' ')} left';
}

/// "3 times left" / "3 مرات متبقية".
String timesLeft(int n, bool ar) {
  if (!ar) return n == 1 ? '1 time left' : '$n times left';
  return arPlural(
    n,
    one: 'مرة واحدة متبقية',
    two: 'مرتان متبقيتان',
    few: '$n مرات متبقية',
    many: '$n مرة متبقية',
    other: '$n مرة متبقية',
  );
}

/// "in 2 days" / "بعد يومين".
String inDays(int n, bool ar) {
  if (!ar) {
    return switch (n) {
      0 => 'today',
      1 => 'tomorrow',
      _ => 'in $n days',
    };
  }
  return switch (n) {
    0 => 'اليوم',
    1 => 'غداً',
    _ => arPlural(
      n,
      one: 'بعد يوم',
      two: 'بعد يومين',
      few: 'بعد $n أيام',
      many: 'بعد $n يوماً',
      other: 'بعد $n يوم',
    ),
  };
}

/// Chip label for an appointment; null when it is in the past.
String? appointmentChip(Appointment a, DateTime now, bool ar) {
  final at = a.scheduledAt;
  if (!at.isAfter(now)) return null;
  final days = DateTime(
    at.year,
    at.month,
    at.day,
  ).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days == 0) return durationLeft(at.difference(now), ar);
  return inDays(days, ar);
}

/// Next time something is due; null when nothing is upcoming.
DateTime? nextDue(Medicine m, DateTime now) =>
    nextDoseTimes(m, now, days: 30).firstOrNull;
