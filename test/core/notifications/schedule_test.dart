import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/notifications/schedule.dart';

Medicine med({
  List<String> times = const ['08:00', '20:00'],
  DateTime? end,
  bool active = true,
}) => Medicine(
  id: 1,
  name: 'm',
  dose: '',
  form: '',
  timesOfDay: times,
  startDate: DateTime(2024, 1, 1),
  endDate: end,
  notes: '',
  active: active,
  remarks: null,
  recordId: null,
);

Appointment appt(DateTime at, {int before = 60}) => Appointment(
  id: 1,
  title: 't',
  scheduledAt: at,
  hospital: '',
  doctor: '',
  notes: '',
  remindBeforeMinutes: before,
  recordId: null,
);

void main() {
  final now = DateTime(2024, 6, 15, 12);

  test('nextDoseTimes skips past times today', () {
    final t = nextDoseTimes(med(), now, days: 2);
    expect(t, [
      DateTime(2024, 6, 15, 20),
      DateTime(2024, 6, 16, 8),
      DateTime(2024, 6, 16, 20),
    ]);
  });

  test('nextDoseTimes empty when endDate passed', () {
    expect(nextDoseTimes(med(end: DateTime(2024, 6, 14)), now), isEmpty);
  });

  test('nextDoseTimes stops after endDate', () {
    final t = nextDoseTimes(med(end: DateTime(2024, 6, 15)), now);
    expect(t, [DateTime(2024, 6, 15, 20)]);
  });

  test('nextDoseTimes empty when times empty or inactive or malformed', () {
    expect(nextDoseTimes(med(times: []), now), isEmpty);
    expect(nextDoseTimes(med(active: false), now), isEmpty);
    expect(nextDoseTimes(med(times: ['xx', '25:00']), now), isEmpty);
  });

  test('appointmentAlerts drops past alerts', () {
    final a = appt(DateTime(2024, 6, 15, 12, 30));
    // 60 min before = 11:30 (past), 1 day before (past)
    expect(appointmentAlerts(a, now), isEmpty);
    final b = appt(DateTime(2024, 6, 16, 13));
    expect(appointmentAlerts(b, now), [
      DateTime(2024, 6, 15, 13),
      DateTime(2024, 6, 16, 12),
    ]);
  });

  test('past appointment schedules nothing', () {
    expect(appointmentAlerts(appt(DateTime(2024, 6, 1)), now), isEmpty);
  });

  test('notification ids', () {
    expect(medicineNotificationId(3, 2), 100302);
    expect(appointmentNotificationId(4, 1), 200041);
  });

  test('dosesOnDay respects start/end', () {
    expect(dosesOnDay(med(), DateTime(2023, 12, 31)), isEmpty);
    expect(dosesOnDay(med(), now), hasLength(2));
    expect(dosesOnDay(med(end: DateTime(2024, 6, 14)), now), isEmpty);
  });
}
