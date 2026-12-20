import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/core/notifications/schedule.dart';

Medicine med({
  int id = 1,
  List<String> times = const ['08:00', '20:00'],
  DateTime? start,
  DateTime? end,
  bool active = true,
  ScheduleType type = ScheduleType.daily,
  int? intervalDays,
  int? weekdays,
  int? intervalHours,
  String? hoursFrom,
  String? hoursUntil,
}) => Medicine(
  id: id,
  name: 'm',
  dose: '',
  form: '',
  timesOfDay: times,
  startDate: start ?? DateTime(2024, 1, 1),
  endDate: end,
  notes: '',
  active: active,
  remarks: null,
  recordId: null,
  scheduleType: type,
  intervalDays: intervalDays,
  weekdays: weekdays,
  intervalHours: intervalHours,
  hoursFrom: hoursFrom,
  hoursUntil: hoursUntil,
);

Appointment appt(DateTime at, {int id = 1, int before = 60}) => Appointment(
  id: id,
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
      final apptHigh = appointmentNotificationId(
        maxAppointmentIdForNotifications,
        9,
      );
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

  group('planReminders', () {
    List<PlannedReminder> plan(
      List<Medicine> meds, {
      List<Appointment> appts = const [],
      int budget = 400,
    }) => planReminders(
      medicines: meds,
      appointments: appts,
      now: now,
      budget: budget,
    );

    test('open-ended medicine repeats daily, one per time of day', () {
      final p = plan([med()]);
      expect(p, hasLength(2));
      expect(p.every((r) => r.daily), isTrue);
      expect(p.map((r) => r.at), [
        DateTime(2024, 6, 16, 8), // 08:00 already passed today
        DateTime(2024, 6, 15, 20),
      ]);
      expect(p.map((r) => r.payload), ['dose|1|08:00', 'dose|1|20:00']);
    });

    test('app not opened for 8 days: open-ended doses still fire', () {
      // Daily repeats have no horizon, so day 8 is covered by the same
      // two notifications scheduled on day 0.
      final p = plan([med()]);
      final day8 = DateTime(2024, 6, 23, 20);
      expect(
        p.any(
          (r) =>
              r.daily &&
              r.at.hour == day8.hour &&
              r.at.minute == day8.minute &&
              !r.at.isAfter(day8),
        ),
        isTrue,
      );
    });

    test('course with an end date uses one-offs up to the end', () {
      final p = plan([med(end: DateTime(2024, 6, 17))]);
      expect(p.any((r) => r.daily), isFalse);
      expect(p.map((r) => r.at), [
        DateTime(2024, 6, 15, 20),
        DateTime(2024, 6, 16, 8),
        DateTime(2024, 6, 16, 20),
        DateTime(2024, 6, 17, 8),
        DateTime(2024, 6, 17, 20),
      ]);
      expect(p.first.payload, startsWith('dose|1|'));
      expect(
        parseDosePayload(p.first.payload)!.scheduled,
        DateTime(2024, 6, 15, 20),
      );
    });

    test('future start date uses one-offs that begin on the start day', () {
      final p = plan([med(start: DateTime(2024, 6, 20))]);
      expect(p.any((r) => r.daily), isFalse);
      expect(p.first.at, DateTime(2024, 6, 20, 8));
    });

    test('stays inside the iOS budget and keeps the earliest one-offs', () {
      final meds = [
        for (var i = 1; i <= 4; i++)
          med(
            id: i,
            times: ['08:00', '14:00', '20:00'],
            end: DateTime(2024, 9, 1),
          ),
        med(id: 9), // open-ended: 2 daily
      ];
      final appts = [appt(DateTime(2024, 6, 20, 10), id: 3)];
      final p = plan(meds, appts: appts, budget: 60);
      expect(p, hasLength(60));
      expect(p.where((r) => r.daily), hasLength(2));
      expect(p.where((r) => r.appointment != null), hasLength(2));
      final oneOffs = p.where((r) => !r.daily && r.medicine != null).toList();
      final latest = oneOffs
          .map((r) => r.at)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      // 56 one-offs over 4 meds x 3 a day = under 5 days.
      expect(latest.isBefore(DateTime(2024, 6, 20, 12)), isTrue);
      expect(p.map((r) => r.id).toSet(), hasLength(60));
    });

    test('ids are unique across medicines and appointments', () {
      final p = plan(
        [med(id: 1000), med(id: 1, end: DateTime(2024, 7, 1))],
        appts: [appt(DateTime(2024, 6, 20, 10), id: 1)],
      );
      expect(p.map((r) => r.id).toSet(), hasLength(p.length));
    });
  });

  group('parseDosePayload', () {
    test('daily payload resolves to the latest HH:mm at or before now', () {
      expect(
        parseDosePayload(
          'dose|4|20:00',
          now: DateTime(2024, 6, 15, 7),
        )!.scheduled,
        DateTime(2024, 6, 14, 20),
      );
      expect(
        parseDosePayload(
          'dose|4|20:00',
          now: DateTime(2024, 6, 15, 21),
        )!.scheduled,
        DateTime(2024, 6, 15, 20),
      );
      expect(
        parseDosePayload(
          'dose|4|20:00',
          now: DateTime(2024, 6, 15, 20),
        )!.medicineId,
        4,
      );
    });

    test('malformed payloads are rejected', () {
      expect(parseDosePayload('dose|x|20:00'), isNull);
      expect(parseDosePayload('dose|1|25:00'), isNull);
      expect(parseDosePayload('appointment|1'), isNull);
      expect(parseDosePayload(null), isNull);
    });
  });
}
