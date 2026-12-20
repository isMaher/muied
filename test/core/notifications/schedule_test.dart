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

  group('notification ids', () {
    const int32Max = 2147483647;

    test('known values', () {
      expect(medicineNotificationId(3, 2), 1000000302);
      expect(appointmentNotificationId(4, 1), 100000041);
    });

    test('medicine 1000 no longer lands on an appointment id', () {
      final meds = {
        for (final id in [1, 999, 1000, 1001, 50000])
          for (var i = 0; i < 100; i++) medicineNotificationId(id, i),
      };
      final appts = {
        for (final id in [1, 10, 100, 1000, 100000])
          for (var i = 0; i < 10; i++) appointmentNotificationId(id, i),
      };
      expect(meds.intersection(appts), isEmpty);
    });

    test('ranges are disjoint and fit in int32 up to the documented max', () {
      final medLow = medicineNotificationId(1, 0);
      final medHigh = medicineNotificationId(maxMedicineIdForNotifications, 99);
      final apptLow = appointmentNotificationId(1, 0);
      final apptHigh =
          appointmentNotificationId(maxAppointmentIdForNotifications, 9);
      expect(medHigh, lessThanOrEqualTo(int32Max));
      expect(apptHigh, lessThan(medLow));
      expect(apptLow, greaterThan(0));
    });

    test('neighbouring ids never share a slot', () {
      expect(
        medicineNotificationId(5, 99),
        lessThan(medicineNotificationId(6, 0)),
      );
      expect(
        appointmentNotificationId(5, 9),
        lessThan(appointmentNotificationId(6, 0)),
      );
    });
  });

  test('dosesOnDay respects start/end', () {
    expect(dosesOnDay(med(), DateTime(2023, 12, 31)), isEmpty);
    expect(dosesOnDay(med(), now), hasLength(2));
    expect(dosesOnDay(med(end: DateTime(2024, 6, 14)), now), isEmpty);
  });
}
