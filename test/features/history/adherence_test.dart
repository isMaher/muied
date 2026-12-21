import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/history/adherence.dart';

Medicine med(
  int id, {
  String name = 'Med',
  List<String> times = const ['08:00', '20:00'],
  DateTime? start,
  DateTime? end,
  bool active = true,
}) => Medicine(
  id: id,
  name: name,
  dose: '',
  form: '',
  timesOfDay: times,
  startDate: start ?? DateTime(2024, 1, 1),
  endDate: end,
  notes: '',
  active: active,
  scheduleType: ScheduleType.daily,
  pillsPerDose: 1,
  refillAt: 7,
);

var _logId = 0;
DoseLog log(int medId, DateTime at, {bool taken = true}) => DoseLog(
  id: ++_logId,
  medicineId: medId,
  scheduledAt: at,
  takenAt: taken ? at.add(const Duration(minutes: 5)) : null,
);

// Saturday 15 June 2024, noon.
final now = DateTime(2024, 6, 15, 12);

void main() {
  test('7 days: 08:00 due today, 20:00 not yet; partial and missed days', () {
    final m = med(1);
    final s = adherenceSummary(
      medicines: [m],
      logs: [
        log(1, DateTime(2024, 6, 15, 8)),
        log(1, DateTime(2024, 6, 14, 8)),
        log(1, DateTime(2024, 6, 14, 20)),
        log(1, DateTime(2024, 6, 13, 8)),
      ],
      now: now,
      days: 7,
    );
    expect(s.start, DateTime(2024, 6, 9));
    final row = s.medicines.single;
    expect(row.days, hasLength(7));
    // 6 full days x 2 + today 1 due.
    expect(row.scheduled, 13);
    expect(row.taken, 4);
    expect(row.days.last.status, DayStatus.taken);
    expect(row.days[5].status, DayStatus.taken);
    expect(row.days[4].status, DayStatus.partial);
    expect(row.days.first.status, DayStatus.missed);
    expect(s.ratio, closeTo(4 / 13, 1e-9));
  });

  test('a dose due later today is upcoming, not missed', () {
    final m = med(1, times: ['20:00']);
    final s = adherenceSummary(medicines: [m], logs: [], now: now, days: 1);
    final d = s.medicines.isEmpty ? null : s.medicines.single.days.single;
    expect(d, isNull, reason: 'nothing due yet, so no row');
    final s7 = adherenceSummary(medicines: [m], logs: [], now: now, days: 7);
    expect(s7.medicines.single.days.last.status, DayStatus.upcoming);
    expect(s7.medicines.single.days.last.scheduled, 0);
  });

  test('a future slot taken early counts as due and taken', () {
    final m = med(1, times: ['20:00']);
    final s = adherenceSummary(
      medicines: [m],
      logs: [log(1, DateTime(2024, 6, 15, 20))],
      now: now,
      days: 1,
    );
    final d = s.medicines.single.days.single;
    expect((d.scheduled, d.taken, d.status), (1, 1, DayStatus.taken));
  });

  test('medicine started mid-range counts only from its start', () {
    final m = med(1, times: ['08:00'], start: DateTime(2024, 6, 13, 15));
    final s = adherenceSummary(medicines: [m], logs: [], now: now, days: 7);
    final row = s.medicines.single;
    expect(row.scheduled, 3); // 13, 14, 15
    expect(row.days.take(4).every((d) => d.status == DayStatus.none), isTrue);
    expect(row.days[4].status, DayStatus.missed);
  });

  test('medicine that ended mid-range stops counting after its end day', () {
    final m = med(1, times: ['08:00'], end: DateTime(2024, 6, 11));
    final s = adherenceSummary(
      medicines: [m],
      logs: [log(1, DateTime(2024, 6, 10, 8))],
      now: now,
      days: 7,
    );
    final row = s.medicines.single;
    expect(row.scheduled, 3); // 9, 10, 11
    expect(row.taken, 1);
    expect(row.days.skip(3).every((d) => d.status == DayStatus.none), isTrue);
  });

  test('medicine ended before the range, paused, or no times: no row', () {
    final s = adherenceSummary(
      medicines: [
        med(1, end: DateTime(2024, 5, 1)),
        med(2, active: false),
        med(3, times: const []),
        med(4, start: DateTime(2024, 7, 1)),
      ],
      logs: [log(2, DateTime(2024, 6, 14, 8))],
      now: now,
      days: 30,
    );
    expect(s.isEmpty, isTrue);
    expect(s.ratio, isNull);
    expect(s.scheduled, 0);
  });

  test('no medicines and no logs: empty', () {
    final s = adherenceSummary(medicines: [], logs: [], now: now, days: 90);
    expect(s.isEmpty, isTrue);
    expect(s.start, DateTime(2024, 3, 18));
  });

  test('no doses logged: everything due is missed', () {
    final s = adherenceSummary(
      medicines: [
        med(1, times: ['08:00']),
      ],
      logs: [],
      now: now,
      days: 30,
    );
    final row = s.medicines.single;
    expect((row.scheduled, row.taken), (30, 0));
    expect(row.ratio, 0);
    expect(row.days.every((d) => d.status == DayStatus.missed), isTrue);
  });

  test('a dose logged twice counts once', () {
    final at = DateTime(2024, 6, 14, 8);
    final s = adherenceSummary(
      medicines: [
        med(1, times: ['08:00']),
      ],
      logs: [log(1, at), log(1, at), log(1, at.toUtc())],
      now: now,
      days: 2,
    );
    final row = s.medicines.single;
    expect((row.scheduled, row.taken), (2, 1));
  });

  test('skipped log (no takenAt) is not taken', () {
    final s = adherenceSummary(
      medicines: [
        med(1, times: ['08:00']),
      ],
      logs: [log(1, DateTime(2024, 6, 15, 8), taken: false)],
      now: now,
      days: 1,
    );
    expect(s.medicines.single.days.single.status, DayStatus.missed);
  });

  test('logs belong to their local day, even when stored as UTC', () {
    final m = med(1, times: ['00:30', '23:30']);
    final s = adherenceSummary(
      medicines: [m],
      logs: [
        log(1, DateTime(2024, 6, 14, 0, 30).toUtc()),
        log(1, DateTime(2024, 6, 14, 23, 30).toUtc()),
      ],
      now: now,
      days: 3,
    );
    final days = s.medicines.single.days;
    expect(days[1].day, DateTime(2024, 6, 14));
    expect((days[1].taken, days[1].status), (2, DayStatus.taken));
    expect(days[0].taken, 0);
    expect(days[2].taken, 0); // 15th: 00:30 due and missed
    expect(days[2].status, DayStatus.missed);
  });

  test('a UTC now is read as local time', () {
    final s = adherenceSummary(
      medicines: [
        med(1, times: ['08:00']),
      ],
      logs: [],
      now: now.toUtc(),
      days: 7,
    );
    expect(s.start, DateTime(2024, 6, 9));
    expect(s.medicines.single.scheduled, 7);
  });

  test('changed schedule: old-time logs fill the day, capped at due', () {
    final m = med(1, times: ['09:00']);
    final s = adherenceSummary(
      medicines: [m],
      logs: [
        log(1, DateTime(2024, 6, 14, 8)),
        log(1, DateTime(2024, 6, 14, 20)),
      ],
      now: now,
      days: 2,
    );
    final d = s.medicines.single.days.first;
    expect((d.scheduled, d.taken, d.status), (1, 1, DayStatus.taken));
  });

  test('rows sorted by name; overall sums all medicines', () {
    final s = adherenceSummary(
      medicines: [
        med(1, name: 'zinc', times: ['08:00']),
        med(2, name: 'Aspirin', times: ['08:00']),
      ],
      logs: [log(2, DateTime(2024, 6, 15, 8))],
      now: now,
      days: 1,
    );
    expect(s.medicines.map((m) => m.medicine.name), ['Aspirin', 'zinc']);
    expect((s.scheduled, s.taken), (2, 1));
    expect(s.ratio, 0.5);
  });
}
