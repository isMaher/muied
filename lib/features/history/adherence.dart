import '../../core/db/database.dart';
import '../../core/notifications/schedule.dart' show dosesOnDay;

/// How one calendar day went for one medicine.
enum DayStatus {
  /// Nothing was scheduled (before start, after end).
  none,

  /// Doses exist today but none is due yet.
  upcoming,

  /// Due doses, none taken.
  missed,

  /// Some due doses taken.
  partial,

  /// Every due dose taken.
  taken,
}

class DayAdherence {
  const DayAdherence({
    required this.day,
    required this.scheduled,
    required this.taken,
    required this.status,
  });

  /// Local midnight of the day.
  final DateTime day;

  /// Doses due by now (past slots, plus future slots already taken).
  final int scheduled;
  final int taken;
  final DayStatus status;
}

class MedicineAdherence {
  const MedicineAdherence({
    required this.medicine,
    required this.days,
    required this.scheduled,
    required this.taken,
  });

  final Medicine medicine;

  /// One entry per day of the range, oldest first.
  final List<DayAdherence> days;
  final int scheduled;
  final int taken;

  /// 0..1, null when nothing was due.
  double? get ratio => scheduled == 0 ? null : taken / scheduled;
}

class AdherenceSummary {
  const AdherenceSummary({
    required this.start,
    required this.days,
    required this.medicines,
  });

  /// Local midnight of the first day of the range.
  final DateTime start;
  final int days;

  /// Medicines with at least one dose due in the range, by name.
  final List<MedicineAdherence> medicines;

  int get scheduled => medicines.fold(0, (n, m) => n + m.scheduled);
  int get taken => medicines.fold(0, (n, m) => n + m.taken);

  /// 0..1, null when nothing was due.
  double? get ratio => scheduled == 0 ? null : taken / scheduled;
  bool get isEmpty => medicines.isEmpty;
}

DateTime _midnight(DateTime t) => DateTime(t.year, t.month, t.day);

/// Adherence for the [days] calendar days ending today (local time).
///
/// Scheduled doses come from [dosesOnDay], so start and end dates, paused
/// medicines and malformed times follow the reminder rules. A dose counts
/// once it is due (its time has passed) or once it has been taken early.
/// Logs are matched by their local calendar day; duplicate logs for the
/// same slot count once. Taken logs whose time no longer matches a slot
/// (the schedule changed) still fill that day's untaken slots, never more
/// than the day's due count.
AdherenceSummary adherenceSummary({
  required List<Medicine> medicines,
  required List<DoseLog> logs,
  required DateTime now,
  required int days,
}) {
  final localNow = now.toLocal();
  final today = _midnight(localNow);
  final start = DateTime(today.year, today.month, today.day - (days - 1));

  // medicineId -> local day -> distinct taken slot instants (ms since epoch).
  final taken = <int, Map<DateTime, Set<int>>>{};
  for (final l in logs) {
    if (l.takenAt == null) continue;
    final at = l.scheduledAt.toLocal();
    taken
        .putIfAbsent(l.medicineId, () => {})
        .putIfAbsent(_midnight(at), () => <int>{})
        .add(at.millisecondsSinceEpoch);
  }

  final out = <MedicineAdherence>[];
  for (final m in medicines) {
    final byDay = taken[m.id] ?? const <DateTime, Set<int>>{};
    final rows = <DayAdherence>[];
    var sumScheduled = 0, sumTaken = 0;
    for (var i = 0; i < days; i++) {
      final day = DateTime(start.year, start.month, start.day + i);
      final slots = dosesOnDay(m, day);
      final logged = byDay[day] ?? const <int>{};
      final slotMs = {for (final s in slots) s.millisecondsSinceEpoch};
      var due = 0, matched = 0;
      for (final s in slots) {
        final hit = logged.contains(s.millisecondsSinceEpoch);
        if (hit || !s.isAfter(localNow)) due++;
        if (hit) matched++;
      }
      final extra = logged.where((ms) => !slotMs.contains(ms)).length;
      final got = (matched + extra).clamp(0, due);
      final status = slots.isEmpty
          ? DayStatus.none
          : due == 0
          ? DayStatus.upcoming
          : got == 0
          ? DayStatus.missed
          : got < due
          ? DayStatus.partial
          : DayStatus.taken;
      rows.add(
        DayAdherence(day: day, scheduled: due, taken: got, status: status),
      );
      sumScheduled += due;
      sumTaken += got;
    }
    if (sumScheduled == 0) continue;
    out.add(
      MedicineAdherence(
        medicine: m,
        days: rows,
        scheduled: sumScheduled,
        taken: sumTaken,
      ),
    );
  }
  out.sort(
    (a, b) => a.medicine.name.toLowerCase().compareTo(
      b.medicine.name.toLowerCase(),
    ),
  );
  return AdherenceSummary(start: start, days: days, medicines: out);
}
