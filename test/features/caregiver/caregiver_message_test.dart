import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/caregiver/caregiver_message.dart';

Medicine med(
  int id,
  String name, {
  List<String> times = const ['08:00', '20:00'],
  DateTime? start,
  bool active = true,
}) => Medicine(
  id: id,
  name: name,
  dose: '',
  form: '',
  timesOfDay: times,
  startDate: start ?? DateTime(2024, 1, 1),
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
  skippedAt: taken ? null : at,
);

// Saturday 15 June 2024.
DateTime at(int h, [int m = 0, int day = 15]) => DateTime(2024, 6, day, h, m);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });

  final en = CaregiverMessage(lang: 'en');
  final ar = CaregiverMessage(lang: 'ar');

  group('today', () {
    test('partial day: missed list and next dose tomorrow', () {
      final meds = [
        med(1, 'Metformin', times: ['08:00', '20:00']),
        med(2, 'Aspirin', times: ['08:00']),
      ];
      final logs = [log(1, at(8)), log(2, at(8))];
      final text = en.today(medicines: meds, logs: logs, now: at(21));
      expect(
        text,
        'Muied — Sat 15 Jun: 2 of 3 doses taken. '
        'Missed: Metformin 20:00. Next: Aspirin, Metformin 08:00 tomorrow.',
      );
    });

    test('next dose later today has no "tomorrow"', () {
      final meds = [med(1, 'Metformin')];
      final text = en.today(
        medicines: meds,
        logs: [log(1, at(8))],
        now: at(12),
      );
      expect(
        text,
        'Muied — Sat 15 Jun: The 1 dose due so far is taken. '
        'Next: Metformin 20:00.',
      );
    });

    test('all taken', () {
      final meds = [med(1, 'A'), med(2, 'B')];
      final logs = [
        log(1, at(8)),
        log(1, at(20)),
        log(2, at(8)),
        log(2, at(20)),
      ];
      final text = en.today(medicines: meds, logs: logs, now: at(22));
      expect(
        text,
        startsWith('Muied — Sat 15 Jun: All 4 doses due so far are taken.'),
      );
      expect(text, isNot(contains('Missed')));
      expect(text, endsWith('Next: A, B 08:00 tomorrow.'));
    });

    test('nothing due yet', () {
      final text = en.today(
        medicines: [
          med(1, 'Aspirin', times: ['20:00']),
        ],
        logs: const [],
        now: at(7),
      );
      expect(
        text,
        'Muied — Sat 15 Jun: No doses due yet today. Next: Aspirin 20:00.',
      );
    });

    test('no medicines at all', () {
      expect(
        en.today(medicines: const [], logs: const [], now: at(9)),
        'Muied — Sat 15 Jun: No doses due yet today.',
      );
    });

    test(
      'a skipped dose counts as missed; an early taken dose is not next',
      () {
        final meds = [med(1, 'Metformin')];
        final logs = [log(1, at(8), taken: false), log(1, at(20))];
        final text = en.today(medicines: meds, logs: logs, now: at(12));
        expect(text, contains('1 of 2 doses taken.'));
        expect(text, contains('Missed: Metformin 08:00.'));
        expect(text, endsWith('Next: Metformin 08:00 tomorrow.'));
      },
    );

    test('missed list is capped at 5', () {
      final meds = [
        for (var i = 1; i <= 7; i++) med(i, 'Med$i', times: ['08:00']),
      ];
      final text = en.today(medicines: meds, logs: const [], now: at(9));
      expect(text, contains('0 of 7 doses taken.'));
      expect(
        text,
        contains(
          'Missed: Med1 08:00, Med2 08:00, Med3 08:00, Med4 08:00, '
          'Med5 08:00 and 2 more.',
        ),
      );
      expect(text, isNot(contains('Med6 08:00,')));
    });

    test('custom time label', () {
      final m = CaregiverMessage(lang: 'en', time: (t) => '${t.hour}h');
      final text = m.today(
        medicines: [
          med(1, 'X', times: ['08:00']),
        ],
        logs: const [],
        now: at(9),
      );
      expect(text, contains('Missed: X 8h.'));
    });

    test('Arabic: header, plural and lists', () {
      final meds = [
        med(1, 'ميتفورمين', times: ['08:00', '20:00']),
        med(2, 'أسبرين', times: ['08:00']),
      ];
      final text = ar.today(
        medicines: meds,
        logs: [log(2, at(8))],
        now: at(21),
      );
      expect(text, startsWith('مُعِدّ — السبت 15 يونيو:'));
      expect(text, contains('أُخذت 1 من 3 جرعات.'));
      expect(text, contains('فائتة: ميتفورمين 08:00، ميتفورمين 20:00.'));
      expect(text, contains('غداً.'));
    });

    test('Arabic dual and single', () {
      final two = ar.today(
        medicines: [med(1, 'أ')],
        logs: const [],
        now: at(21),
      );
      expect(two, contains('أُخذت 0 من جرعتين.'));
      final one = ar.today(
        medicines: [
          med(1, 'أ', times: ['08:00']),
        ],
        logs: const [],
        now: at(9),
      );
      expect(one, contains('لم تُؤخذ الجرعة المستحقة.'));
      final none = ar.today(medicines: const [], logs: const [], now: at(9));
      expect(none, contains('لا جرعات مستحقة حتى الآن اليوم.'));
    });

    test('Arabic: 11 or more uses the singular noun', () {
      final meds = [
        for (var i = 1; i <= 11; i++) med(i, 'د$i', times: ['08:00']),
      ];
      final text = ar.today(medicines: meds, logs: const [], now: at(9));
      expect(text, contains('أُخذت 0 من 11 جرعة.'));
      expect(text, contains('و6 غيرها.'));
    });
  });

  group('week', () {
    test('counts, percent and missed medicines by count', () {
      final meds = [
        med(1, 'Metformin', times: ['08:00']),
        med(2, 'Aspirin', times: ['08:00']),
      ];
      final logs = [
        for (var d = 9; d <= 15; d++) log(2, at(8, 0, d)),
        for (var d = 12; d <= 15; d++) log(1, at(8, 0, d)),
      ];
      final text = en.week(medicines: meds, logs: logs, now: at(12));
      expect(
        text,
        'Muied — 9 Jun – 15 Jun: 11 of 14 doses taken (79%). '
        'Missed: Metformin (3).',
      );
    });

    test('all taken', () {
      final meds = [
        med(1, 'A', times: ['08:00']),
      ];
      final logs = [for (var d = 9; d <= 15; d++) log(1, at(8, 0, d))];
      expect(
        en.week(medicines: meds, logs: logs, now: at(12)),
        'Muied — 9 Jun – 15 Jun: All 7 doses due were taken.',
      );
    });

    test('nothing due', () {
      expect(
        en.week(medicines: const [], logs: const [], now: at(12)),
        'Muied — 9 Jun – 15 Jun: No doses were due.',
      );
    });

    test('missed list is capped at 5', () {
      final meds = [
        for (var i = 1; i <= 6; i++) med(i, 'Med$i', times: ['08:00']),
      ];
      final text = en.week(medicines: meds, logs: const [], now: at(12));
      expect(text, contains('0 of 42 doses taken (0%).'));
      expect(text, contains('Med5 (7) and 1 more.'));
    });

    test('Arabic', () {
      final meds = [
        med(1, 'أسبرين', times: ['08:00']),
      ];
      final logs = [for (var d = 10; d <= 15; d++) log(1, at(8, 0, d))];
      final text = ar.week(medicines: meds, logs: logs, now: at(12));
      expect(text, startsWith('مُعِدّ — 9 يونيو – 15 يونيو:'));
      expect(text, contains('أُخذت 6 من 7 جرعات (86٪).'));
      expect(text, contains('فائتة: أسبرين (1).'));
      final all = ar.week(
        medicines: meds,
        logs: [...logs, log(1, at(8, 0, 9))],
        now: at(12),
      );
      expect(all, contains('أُخذت كل الجرعات المستحقة، وعددها 7.'));
    });
  });
}
