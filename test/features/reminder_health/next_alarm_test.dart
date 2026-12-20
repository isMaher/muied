import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/reminder_health/reminder_health_platform.dart';

void main() {
  final now = DateTime(2024, 6, 15, 12);
  String oneOff(DateTime at) => 'dose|1|${at.millisecondsSinceEpoch}';

  test('picks the earliest future one-off dose', () {
    final a = DateTime(2024, 6, 15, 20);
    final b = DateTime(2024, 6, 15, 14);
    expect(nextAlarmFrom([oneOff(a), oneOff(b)], now), b);
  });

  test('skips past doses, appointments and broken payloads', () {
    expect(
      nextAlarmFrom([
        oneOff(DateTime(2024, 6, 15, 8)),
        'appointment|3',
        'dose|x',
        'dose|1|abc',
        null,
      ], now),
      isNull,
    );
  });

  test('daily HH:mm payload rolls to tomorrow when the time passed', () {
    expect(nextAlarmFrom(['dose|1|08:00'], now), DateTime(2024, 6, 16, 8));
    expect(nextAlarmFrom(['dose|1|21:30'], now), DateTime(2024, 6, 15, 21, 30));
  });

  test('mixes daily and one-off forms', () {
    final at = DateTime(2024, 6, 15, 13);
    expect(nextAlarmFrom(['dose|1|21:30', oneOff(at)], now), at);
  });

  test('problems counts only false flags', () {
    const s = ReminderHealthSnapshot(
      notifications: false,
      exactAlarms: true,
      battery: false,
    );
    expect(s.problems, 2);
    expect(const ReminderHealthSnapshot().problems, 0);
  });
}
