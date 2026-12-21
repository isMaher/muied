import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/reminders/countdown.dart';
import 'package:mouid/l10n/l10n.dart';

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
  final en = l10nFor('en');
  final ar = l10nFor('ar');
  final now = DateTime(2024, 6, 15, 12);

  test('duration and times labels en/ar', () {
    expect(
      durationLeft(const Duration(hours: 2, minutes: 13), en),
      '2h 13m left',
    );
    expect(durationLeft(const Duration(minutes: 5), en), '5m left');
    expect(durationLeft(const Duration(hours: 2), en), '2h left');
    expect(durationLeft(const Duration(hours: 2), ar), 'متبقٍ 2س');
    expect(durationLeft(const Duration(minutes: -3), en), '0m left');
    expect(
      durationLeft(const Duration(hours: 2, minutes: 13), ar),
      'متبقٍ 2س 13د',
    );
    expect(timesLeft(3, en), '3 times left');
    expect(timesLeft(3, ar), '3 مرات متبقية');
    expect(inDays(2, en), 'in 2 days');
    expect(inDays(2, ar), 'بعد يومين');
    expect(timesLeft(1, en), '1 time left');
    expect(timesLeft(1, ar), 'مرة واحدة متبقية');
    expect(timesLeft(2, ar), 'مرتان متبقيتان');
    expect(inDays(0, en), 'today');
    expect(inDays(1, en), 'tomorrow');
    expect(inDays(0, ar), 'اليوم');
    expect(inDays(1, ar), 'غداً');
  });

  test('appointment chip', () {
    expect(
      appointmentChip(appt(DateTime(2024, 6, 17, 9)), now, en),
      'in 2 days',
    );
    expect(
      appointmentChip(appt(DateTime(2024, 6, 15, 14, 13)), now, ar),
      'متبقٍ 2س 13د',
    );
    expect(appointmentChip(appt(DateTime(2024, 6, 1)), now, en), isNull);
  });
}
