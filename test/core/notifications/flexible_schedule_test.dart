import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/core/notifications/schedule.dart';

import 'schedule_test.dart' show med;

const mon = 1 << 0, wed = 1 << 2, fri = 1 << 4, sun = 1 << 6;

List<String> hhmm(List<DateTime> ts) => [
  for (final t in ts)
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
];

void main() {
  group('dosesOnDay by schedule type', () {
    // 2024-06-03 is a Monday.
    final start = DateTime(2024, 6, 3);
    final cases =
        <
          ({
            String name,
            ScheduleType type,
            Map<String, Object?> extra,
            Map<DateTime, List<String>> want,
          })
        >[
          (
            name: 'daily',
            type: ScheduleType.daily,
            extra: {},
            want: {
              DateTime(2024, 6, 3): ['08:00', '20:00'],
              DateTime(2024, 6, 4): ['08:00', '20:00'],
              DateTime(2024, 6, 2): [], // before start
            },
          ),
          (
            name: 'every 3 days from the start date',
            type: ScheduleType.everyNDays,
            extra: {'intervalDays': 3},
            want: {
              DateTime(2024, 6, 3): ['08:00', '20:00'],
              DateTime(2024, 6, 4): [],
              DateTime(2024, 6, 5): [],
              DateTime(2024, 6, 6): ['08:00', '20:00'],
              DateTime(2024, 6, 30): ['08:00', '20:00'], // 27 days later
              DateTime(2024, 7, 3): [
                '08:00',
                '20:00',
              ], // 30 days, across a month
            },
          ),
          (
            name: 'every 2 days with a start time mid-day',
            type: ScheduleType.everyNDays,
            extra: {'intervalDays': 2, 'startAt': DateTime(2024, 6, 3, 17, 45)},
            want: {
              DateTime(2024, 6, 5): ['08:00', '20:00'],
              DateTime(2024, 6, 6): [],
            },
          ),
          (
            name: 'Mon, Wed, Fri',
            type: ScheduleType.weekdays,
            extra: {'weekdays': mon | wed | fri},
            want: {
              DateTime(2024, 6, 3): ['08:00', '20:00'], // Mon
              DateTime(2024, 6, 4): [], // Tue
              DateTime(2024, 6, 5): ['08:00', '20:00'], // Wed
              DateTime(2024, 6, 7): ['08:00', '20:00'], // Fri
              DateTime(2024, 6, 8): [], // Sat
              DateTime(2024, 6, 9): [], // Sun
            },
          ),
          (
            name: 'Sunday only',
            type: ScheduleType.weekdays,
            extra: {'weekdays': sun},
            want: {
              DateTime(2024, 6, 9): ['08:00', '20:00'],
              DateTime(2024, 6, 10): [],
            },
          ),
          (
            name: 'every 4 hours 08:00-20:00 ignores timesOfDay',
            type: ScheduleType.everyNHours,
            extra: {
              'intervalHours': 4,
              'hoursFrom': '08:00',
              'hoursUntil': '20:00',
            },
            want: {
              DateTime(2024, 6, 3): ['08:00', '12:00', '16:00', '20:00'],
              DateTime(2024, 6, 4): ['08:00', '12:00', '16:00', '20:00'],
            },
          ),
          (
            name: 'every 6 hours stops before the end time',
            type: ScheduleType.everyNHours,
            extra: {
              'intervalHours': 6,
              'hoursFrom': '07:30',
              'hoursUntil': '22:00',
            },
            want: {
              DateTime(2024, 6, 3): ['07:30', '13:30', '19:30'],
            },
          ),
          (
            name: 'as needed has no doses',
            type: ScheduleType.asNeeded,
            extra: {},
            want: {DateTime(2024, 6, 3): [], DateTime(2024, 6, 4): []},
          ),
        ];
    for (final c in cases) {
      test(c.name, () {
        final m = med(
          start: (c.extra['startAt'] as DateTime?) ?? start,
          type: c.type,
          intervalDays: c.extra['intervalDays'] as int?,
          weekdays: c.extra['weekdays'] as int?,
          intervalHours: c.extra['intervalHours'] as int?,
          hoursFrom: c.extra['hoursFrom'] as String?,
          hoursUntil: c.extra['hoursUntil'] as String?,
        );
        for (final e in c.want.entries) {
          final want = e.value;
          expect(hhmm(dosesOnDay(m, e.key)), want, reason: '${e.key}');
          // Any time on that day gives the same answer.
          expect(
            hhmm(dosesOnDay(m, e.key.add(const Duration(hours: 23)))),
            want,
            reason: '${e.key} late',
          );
        }
      });
    }

    test('every N days respects the end date', () {
      final m = med(
        start: start,
        end: DateTime(2024, 6, 6),
        type: ScheduleType.everyNDays,
        intervalDays: 3,
      );
      expect(dosesOnDay(m, DateTime(2024, 6, 6)), hasLength(2));
      expect(dosesOnDay(m, DateTime(2024, 6, 9)), isEmpty);
    });

    test('weekdays with a null mask falls back to every day', () {
      final m = med(start: start, type: ScheduleType.weekdays);
      expect(dosesOnDay(m, DateTime(2024, 6, 4)), hasLength(2));
    });
  });

  group('DST and calendar boundaries', () {
    // Spring forward and fall back dates in Europe and North America; local
    // days there last 23 or 25 hours, which must not shift the day count.
    final dstDays = [
      DateTime(2024, 3, 10), // US spring forward
      DateTime(2024, 3, 31), // EU spring forward
      DateTime(2024, 10, 27), // EU fall back
      DateTime(2024, 11, 3), // US fall back
    ];

    test('calendarDaysBetween counts calendar days across DST changes', () {
      for (final d in dstDays) {
        final before = DateTime(d.year, d.month, d.day - 1);
        final after = DateTime(d.year, d.month, d.day + 1);
        expect(calendarDaysBetween(before, after), 2, reason: '$d');
        expect(calendarDaysBetween(before, d), 1, reason: '$d');
        // Late-evening start: the hour of day is ignored.
        expect(
          calendarDaysBetween(
            DateTime(before.year, before.month, before.day, 23, 59),
            after,
          ),
          2,
          reason: '$d',
        );
      }
      expect(
        calendarDaysBetween(DateTime(2024, 1, 1), DateTime(2025, 1, 1)),
        366,
      );
      expect(
        calendarDaysBetween(DateTime(2024, 6, 5), DateTime(2024, 6, 3)),
        -2,
      );
    });

    test('every 2 days keeps its rhythm through a whole year', () {
      final m = med(
        start: DateTime(2024, 1, 1),
        type: ScheduleType.everyNDays,
        intervalDays: 2,
        times: ['09:00'],
      );
      var expected = true;
      for (
        var d = DateTime(2024, 1, 1);
        d.year == 2024;
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        expect(dosesOnDay(m, d).isNotEmpty, expected, reason: '$d');
        expected = !expected;
      }
    });

    test('dose times stay on their own calendar day on DST days', () {
      final m = med(
        start: DateTime(2024, 1, 1),
        times: ['00:00', '12:00', '23:59'],
      );
      for (final d in dstDays) {
        final doses = dosesOnDay(m, d);
        expect(doses, hasLength(3), reason: '$d');
        for (final t in doses) {
          expect(
            (t.year, t.month, t.day),
            (d.year, d.month, d.day),
            reason: '$t',
          );
        }
        expect(doses, orderedEquals([...doses]..sort()));
      }
    });

    test('a time in a DST gap is kept once', () {
      // 02:30 does not exist on spring-forward days in some zones and is
      // normalised forward; it must never produce two slots for one instant.
      final m = med(start: DateTime(2024, 1, 1), times: ['02:30', '03:30']);
      for (final d in dstDays) {
        final doses = dosesOnDay(m, d);
        expect(doses.toSet(), hasLength(doses.length), reason: '$d');
        expect(doses, isNotEmpty);
      }
    });

    test('weekday mask follows the local weekday, not UTC', () {
      final m = med(
        start: DateTime(2024, 1, 1),
        type: ScheduleType.weekdays,
        weekdays: sun,
        times: ['23:30'],
      );
      // Sunday 2024-03-31 (EU spring forward) late in the evening.
      expect(hhmm(dosesOnDay(m, DateTime(2024, 3, 31, 23))), ['23:30']);
      expect(dosesOnDay(m, DateTime(2024, 4, 1, 0, 30)), isEmpty);
    });
  });

  group('hourlyTimes', () {
    test('table', () {
      final cases = <(String, String, int, List<String>)>[
        ('08:00', '20:00', 4, ['08:00', '12:00', '16:00', '20:00']),
        ('08:00', '08:00', 4, ['08:00']),
        ('00:00', '23:59', 8, ['00:00', '08:00', '16:00']),
        ('09:15', '12:00', 1, ['09:15', '10:15', '11:15']),
        ('20:00', '08:00', 4, []), // end before start
        ('xx', '08:00', 4, []),
        ('08:00', '20:00', 0, []),
      ];
      for (final (from, until, n, want) in cases) {
        expect(hourlyTimes(from, until, n), want, reason: '$from-$until/$n');
      }
    });
  });

  group('notifications for non-daily schedules', () {
    final now = DateTime(2024, 6, 3, 12); // Monday noon

    List<PlannedReminder> plan(List medicines) => planReminders(
      medicines: medicines.cast(),
      appointments: const [],
      now: now,
      budget: iosReminderBudget,
      horizonDays: 14,
    );

    test('only plain daily schedules repeat daily', () {
      expect(repeatsDaily(med(), now), isTrue);
      for (final type in ScheduleType.values.where(
        (t) => t != ScheduleType.daily,
      )) {
        expect(repeatsDaily(med(type: type), now), isFalse, reason: '$type');
      }
    });

    test('weekdays get one-offs on the chosen days only', () {
      final p = plan([
        med(type: ScheduleType.weekdays, weekdays: mon | fri, times: ['20:00']),
      ]);
      expect(p.every((r) => !r.daily), isTrue);
      // Today's 20:00 dose also gets its 20:30 follow-up; doses only here.
      final doses = p.where((r) => !r.followUp);
      expect(doses.map((r) => r.at).toList(), [
        DateTime(2024, 6, 3, 20),
        DateTime(2024, 6, 7, 20),
        DateTime(2024, 6, 10, 20),
        DateTime(2024, 6, 14, 20),
      ]);
      expect(p.map((r) => r.id).toSet(), hasLength(p.length));
    });

    test('every N days counts from the start date', () {
      final p = plan([
        med(
          start: DateTime(2024, 6, 1),
          type: ScheduleType.everyNDays,
          intervalDays: 3,
          times: ['09:00'],
        ),
      ]);
      final doses = p.where((r) => !r.followUp);
      expect(doses.map((r) => r.at).take(3).toList(), [
        DateTime(2024, 6, 4, 9),
        DateTime(2024, 6, 7, 9),
        DateTime(2024, 6, 10, 9),
      ]);
    });

    test('every N hours schedules each slot as a one-off', () {
      final p = plan([
        med(
          type: ScheduleType.everyNHours,
          intervalHours: 6,
          hoursFrom: '06:00',
          hoursUntil: '18:00',
        ),
      ]);
      expect(p.first.at, DateTime(2024, 6, 3, 18));
      expect(p[1].at, DateTime(2024, 6, 4, 6));
      expect(p.every((r) => !r.daily), isTrue);
      expect(
        p.every((r) => parseDosePayload(r.payload)!.scheduled == r.at),
        isTrue,
      );
    });

    test('as needed schedules nothing', () {
      expect(plan([med(type: ScheduleType.asNeeded)]), isEmpty);
      expect(nextDoseTimes(med(type: ScheduleType.asNeeded), now), isEmpty);
    });
  });
}
