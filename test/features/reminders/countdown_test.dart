import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/reminders/countdown.dart';

Medicine med(List<String> times) => Medicine(
  id: 1,
  name: 'm',
  dose: '',
  form: '',
  timesOfDay: times,
  startDate: DateTime(2024, 1, 1),
  notes: '',
  active: true,
  scheduleType: ScheduleType.daily,
  pillsPerDose: 1,
  refillAt: 7,
);

Appointment appt(DateTime at) => Appointment(
  id: 1,
  title: 't',
  scheduledAt: at,
  hospital: '',
  doctor: '',
  notes: '',
  remindBeforeMinutes: 60,
);

void main() {
  final now = DateTime(2024, 6, 15, 12);

  test('duration and times labels en/ar', () {
    expect(
      durationLeft(const Duration(hours: 2, minutes: 13), false),
      '2h 13m left',
    );
    expect(durationLeft(const Duration(minutes: 5), false), '5m left');
    expect(
      durationLeft(const Duration(hours: 2, minutes: 13), true),
      'متبقٍ 2س 13د',
    );
    expect(timesLeft(3, false), '3 times left');
    expect(timesLeft(3, true), '3 مرات متبقية');
    expect(inDays(2, false), 'in 2 days');
    expect(inDays(2, true), 'بعد يومين');
  });

  test('medicine chips: next dose and times left today', () {
    expect(medicineChips(med(['13:30', '15:00', '20:00']), now, false), [
      '1h 30m left',
      '3 times left',
    ]);
    expect(medicineChips(med(['13:30']), now, false), ['1h 30m left']);
  });

  test('medicine chips: nothing left today points to tomorrow', () {
    expect(medicineChips(med(['08:00']), now, false), ['tomorrow']);
    expect(medicineChips(med([]), now, false), isEmpty);
  });

  test('appointment chip', () {
    expect(
      appointmentChip(appt(DateTime(2024, 6, 17, 9)), now, false),
      'in 2 days',
    );
    expect(
      appointmentChip(appt(DateTime(2024, 6, 15, 14, 13)), now, true),
      'متبقٍ 2س 13د',
    );
    expect(appointmentChip(appt(DateTime(2024, 6, 1)), now, false), isNull);
  });
}
