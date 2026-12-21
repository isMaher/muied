import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/core/notifications/schedule.dart';
import 'package:mouid/features/home/home_data.dart';

Medicine med(int id, List<String> times) => Medicine(
  id: id,
  name: 'm$id',
  dose: '',
  form: '',
  timesOfDay: times,
  startDate: DateTime(2026, 1, 1),
  notes: '',
  active: true,
  scheduleType: ScheduleType.daily,
  pillsPerDose: 1,
  refillAt: 7,
);

DoseLog log(int medId, DateTime at, {bool skipped = false}) => DoseLog(
  id: 1,
  medicineId: medId,
  scheduledAt: at,
  takenAt: skipped ? null : at,
  skippedAt: skipped ? at : null,
);

void main() {
  // A daily dose at 15:00 on 20 Dec 2026.
  final dose = DateTime(2026, 12, 20, 15);
  final tomorrow = DateTime(2026, 12, 21, 15);
  final meds = [
    med(1, ['15:00']),
  ];
  NextDose? at(DateTime now, {List<DoseLog> logs = const []}) =>
      computeNextDose(meds, now, logs: logs);

  test('the grace window is 60 minutes', () {
    expect(doseDueGrace, const Duration(minutes: 60));
  });

  test('before the dose: counts down to it', () {
    final d = at(DateTime(2026, 12, 20, 14, 30))!;
    expect(d.time, dose);
    expect(d.isDueAt(DateTime(2026, 12, 20, 14, 30)), isFalse);
  });

  test('at the dose time: due now', () {
    final d = at(dose)!;
    expect(d.time, dose);
    expect(d.isDueAt(dose), isTrue);
  });

  test('2 minutes after, unlogged: still the card dose, not tomorrow', () {
    final now = dose.add(const Duration(minutes: 2));
    final d = at(now)!;
    expect(d.time, dose);
    expect(d.isDueAt(now), isTrue);
  });

  test('59 minutes after: still due', () {
    expect(at(dose.add(const Duration(minutes: 59)))!.time, dose);
  });

  test('60 and 61 minutes after: moves on to tomorrow', () {
    expect(at(dose.add(const Duration(minutes: 60)))!.time, tomorrow);
    expect(at(dose.add(const Duration(minutes: 61)))!.time, tomorrow);
  });

  test('taken: moves on right away', () {
    final now = dose.add(const Duration(minutes: 2));
    expect(at(now, logs: [log(1, dose)])!.time, tomorrow);
  });

  test('skipped: moves on right away', () {
    final now = dose.add(const Duration(minutes: 2));
    expect(at(now, logs: [log(1, dose, skipped: true)])!.time, tomorrow);
  });

  test('a future dose logged early stays, so the card can show it done', () {
    final now = dose.subtract(const Duration(minutes: 5));
    expect(at(now, logs: [log(1, dose)])!.time, dose);
  });

  test('two medicines: the overdue one first, then the next', () {
    final two = [
      med(1, ['15:00']),
      med(2, ['15:30']),
    ];
    final now = DateTime(2026, 12, 20, 15, 40);
    // Both due: the older one shows until it is logged.
    final d = computeNextDose(two, now)!;
    expect((d.medicine.id, d.time), (1, dose));
    final after = computeNextDose(two, now, logs: [log(1, dose)])!;
    expect(
      (after.medicine.id, after.time),
      (2, DateTime(2026, 12, 20, 15, 30)),
    );
    // Before the second is due, the first still leads.
    final early = computeNextDose(two, DateTime(2026, 12, 20, 15, 10))!;
    expect(early.medicine.id, 1);
    // Once the first window ends, the second (due 15:30) shows.
    final late = computeNextDose(two, DateTime(2026, 12, 20, 16, 5))!;
    expect((late.medicine.id, late.time), (2, DateTime(2026, 12, 20, 15, 30)));
  });

  test('a late-evening dose stays due past midnight', () {
    final m = [
      med(1, ['23:30']),
    ];
    final d = computeNextDose(m, DateTime(2026, 12, 21, 0, 10))!;
    expect(d.time, DateTime(2026, 12, 20, 23, 30));
    expect(
      computeNextDose(m, DateTime(2026, 12, 21, 0, 31))!.time,
      DateTime(2026, 12, 21, 23, 30),
    );
  });
}
