import '../../core/db/database.dart';
import '../../core/notifications/schedule.dart';

String _digits(int n, bool ar) {
  final s = n.toString();
  if (!ar) return s;
  const d = '٠١٢٣٤٥٦٧٨٩';
  return s.split('').map((c) => d[int.parse(c)]).join();
}

/// "2h 13m left" / "متبقٍ ٢س ١٣د".
String durationLeft(Duration d, bool ar) {
  final total = d.inMinutes < 0 ? 0 : d.inMinutes;
  final h = total ~/ 60;
  final m = total % 60;
  final parts = <String>[];
  if (ar) {
    if (h > 0) parts.add('${_digits(h, ar)}س');
    if (m > 0 || h == 0) parts.add('${_digits(m, ar)}د');
    return 'متبقٍ ${parts.join(' ')}';
  }
  if (h > 0) parts.add('${h}h');
  if (m > 0 || h == 0) parts.add('${m}m');
  return '${parts.join(' ')} left';
}

/// "3 times left" / "٣ مرات متبقية".
String timesLeft(int n, bool ar) {
  if (!ar) return n == 1 ? '1 time left' : '$n times left';
  if (n == 1) return 'مرة واحدة متبقية';
  if (n == 2) return 'مرتان متبقيتان';
  if (n <= 10) return '${_digits(n, ar)} مرات متبقية';
  return '${_digits(n, ar)} مرة متبقية';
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
    2 => 'بعد يومين',
    <= 10 => 'بعد ${_digits(n, ar)} أيام',
    _ => 'بعد ${_digits(n, ar)} يوماً',
  };
}

/// Chip labels for a medicine: next dose countdown plus doses left today.
List<String> medicineChips(Medicine m, DateTime now, bool ar) {
  final today = dosesOnDay(m, now).where((t) => t.isAfter(now)).toList();
  if (today.isNotEmpty) {
    return [
      durationLeft(today.first.difference(now), ar),
      if (today.length > 1) timesLeft(today.length, ar),
    ];
  }
  final next = nextDoseTimes(m, now, days: 30);
  if (next.isEmpty) return const [];
  final n = next.first;
  final days = DateTime(
    n.year,
    n.month,
    n.day,
  ).difference(DateTime(now.year, now.month, now.day)).inDays;
  return [inDays(days, ar)];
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
