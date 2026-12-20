import '../db/database.dart';

const _maxPerMedicine = 100;
const _maxPerAppointment = 10;

int medicineNotificationId(int medicineId, int index) =>
    100000 + medicineId * 100 + index.clamp(0, _maxPerMedicine - 1);

int appointmentNotificationId(int appointmentId, int index) =>
    200000 + appointmentId * 10 + index.clamp(0, _maxPerAppointment - 1);

/// Parses "HH:mm"; null when malformed.
({int hour, int minute})? parseTimeOfDay(String s) {
  final parts = s.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
    return null;
  }
  return (hour: h, minute: m);
}

/// Future dose times for the next [days] days (today included), sorted.
/// Empty when the medicine is inactive, has no times, or has ended.
List<DateTime> nextDoseTimes(Medicine m, DateTime now, {int days = 7}) {
  if (!m.active || m.timesOfDay.isEmpty) return const [];
  final times = m.timesOfDay.map(parseTimeOfDay).nonNulls.toList();
  if (times.isEmpty) return const [];
  final start = DateTime(m.startDate.year, m.startDate.month, m.startDate.day);
  final end = m.endDate == null
      ? null
      : DateTime(m.endDate!.year, m.endDate!.month, m.endDate!.day + 1);
  final out = <DateTime>[];
  for (var d = 0; d < days; d++) {
    for (final t in times) {
      final at = DateTime(now.year, now.month, now.day + d, t.hour, t.minute);
      if (!at.isAfter(now)) continue;
      if (at.isBefore(start)) continue;
      if (end != null && !at.isBefore(end)) continue;
      out.add(at);
    }
  }
  out.sort();
  return out.take(_maxPerMedicine).toList();
}

/// Alerts at (time - remindBefore) and (time - 1 day); only future ones.
List<DateTime> appointmentAlerts(Appointment a, DateTime now) {
  final at = a.scheduledAt;
  final candidates = <DateTime>[
    if (a.remindBeforeMinutes > 0)
      at.subtract(Duration(minutes: a.remindBeforeMinutes)),
    at.subtract(const Duration(days: 1)),
  ];
  final out = <DateTime>{...candidates.where((t) => t.isAfter(now))}.toList()
    ..sort();
  return out;
}

/// All dose times of [m] on the calendar day of [day] (past ones included),
/// respecting active flag and start/end dates.
List<DateTime> dosesOnDay(Medicine m, DateTime day) {
  if (!m.active) return const [];
  final d0 = DateTime(day.year, day.month, day.day);
  final start = DateTime(m.startDate.year, m.startDate.month, m.startDate.day);
  if (d0.isBefore(start)) return const [];
  if (m.endDate != null) {
    final end = DateTime(m.endDate!.year, m.endDate!.month, m.endDate!.day);
    if (d0.isAfter(end)) return const [];
  }
  final out =
      m.timesOfDay
          .map(parseTimeOfDay)
          .nonNulls
          .map((t) => DateTime(d0.year, d0.month, d0.day, t.hour, t.minute))
          .toList()
        ..sort();
  return out;
}

/// True when [at] is set and strictly after [now].
bool isFutureAppointment(DateTime? at, DateTime now) =>
    at != null && at.isAfter(now);
