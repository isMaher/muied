import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/models/enums.dart';
import 'package:mouid/features/widget/widget_data.dart';

Medicine med(
  String name, {
  int id = 1,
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
  startDate: start ?? DateTime(2026, 1, 1),
  endDate: end,
  notes: '',
  active: active,
  scheduleType: ScheduleType.daily,
  pillsPerDose: 1,
  refillAt: 7,
  remarks: null,
  recordId: null,
);

DoseLog log(int medId, DateTime at, {bool skipped = false}) => DoseLog(
  id: 1,
  medicineId: medId,
  scheduledAt: at,
  takenAt: skipped ? null : at,
  skippedAt: skipped ? at : null,
);

// Fixed clock: 20 Dec 2026, 12:30.
final now = DateTime(2026, 12, 20, 12, 30);

WidgetData build(
  List<Medicine> meds, {
  List<DoseLog> logs = const [],
  bool locked = false,
  String lang = 'en',
  DateTime? at,
}) => buildWidgetData(
  medicines: meds,
  logs: logs,
  now: at ?? now,
  locked: locked,
  languageCode: lang,
);

void main() {
  group('next dose selection', () {
    test('picks the earliest future dose today', () {
      final d = build([
        med('Panadol', id: 1, times: ['08:00', '20:00']),
        med('Metformin', id: 2, times: ['14:15']),
      ]);
      final e = d.entryAt(now)!;
      expect(e.primary, 'Metformin');
      expect(e.secondary, '14:15');
      expect(e.at, DateTime(2026, 12, 20, 14, 15));
    });

    test('doses at the same minute share one entry', () {
      final d = build([
        med('A', id: 1, times: ['20:00']),
        med('B', id: 2, times: ['20:00']),
      ]);
      expect(d.entryAt(now)!.primary, 'A, B');
    });

    test('a dose marked taken or skipped is left out', () {
      final d = build(
        [
          med('A', id: 1, times: ['14:00']),
          med('B', id: 2, times: ['15:00']),
          med('C', id: 3, times: ['16:00']),
        ],
        logs: [
          log(1, DateTime(2026, 12, 20, 14)),
          log(2, DateTime(2026, 12, 20, 15), skipped: true),
        ],
      );
      expect(d.entryAt(now)!.primary, 'C');
    });

    test('skips inactive, not yet started and ended medicines', () {
      final d = build([
        med('Off', id: 1, times: ['13:00'], active: false),
        med('Later', id: 2, times: ['13:00'], start: DateTime(2026, 12, 21)),
        med('Ended', id: 3, times: ['13:00'], end: DateTime(2026, 12, 19)),
        med('On', id: 4, times: ['18:00']),
      ]);
      expect(d.entryAt(now)!.primary, 'On');
    });

    test('an unlogged dose stays shown as due for 60 minutes', () {
      final d = build([
        med('A', times: ['14:00', '18:00']),
      ]);
      final at14 = DateTime(2026, 12, 20, 14);
      final e = d.entryAt(at14)!;
      expect(e.at, at14);
      expect(
        d.secondaryAt(e, at14.subtract(const Duration(minutes: 1))),
        '14:00',
      );
      expect(d.secondaryAt(e, at14), 'Due now · 14:00');
      final plus2 = at14.add(const Duration(minutes: 2));
      expect(d.entryAt(plus2)!.at, at14);
      expect(d.entryAt(at14.add(const Duration(minutes: 59)))!.at, at14);
      expect(
        d.entryAt(at14.add(const Duration(minutes: 61)))!.secondary,
        '18:00',
      );
    });

    test('built after the time: the due dose is kept, a logged one is not', () {
      final plus2 = DateTime(2026, 12, 20, 15, 2);
      final meds = [
        med('A', times: ['15:00']),
      ];
      final due = build(meds, at: plus2);
      expect(due.entryAt(plus2)!.at, DateTime(2026, 12, 20, 15));
      expect(due.secondaryAt(due.entryAt(plus2)!, plus2), 'Due now · 15:00');
      for (final skipped in [false, true]) {
        final logged = build(
          meds,
          at: plus2,
          logs: [log(1, DateTime(2026, 12, 20, 15), skipped: skipped)],
        );
        expect(logged.entryAt(plus2), isNull);
        expect(logged.entries.single.at, DateTime(2026, 12, 21, 15));
      }
      final late = build(meds, at: DateTime(2026, 12, 20, 16, 1));
      expect(late.entryAt(DateTime(2026, 12, 20, 16, 1)), isNull);
    });

    test('two medicines: the overdue one first, until it is logged', () {
      final now = DateTime(2026, 12, 20, 15, 40);
      final meds = [
        med('A', id: 1, times: ['15:00']),
        med('B', id: 2, times: ['15:30']),
      ];
      expect(build(meds, at: now).entryAt(now)!.primary, 'A');
      final after = build(
        meds,
        at: now,
        logs: [log(1, DateTime(2026, 12, 20, 15))],
      );
      expect(after.entryAt(now)!.primary, 'B');
    });

    test('a late-evening dose stays due past midnight', () {
      final now = DateTime(2026, 12, 21, 0, 10);
      final d = build([
        med('A', times: ['23:30']),
      ], at: now);
      expect(d.entryAt(now)!.at, DateTime(2026, 12, 20, 23, 30));
    });

    test('tomorrow\'s doses show only once tomorrow comes', () {
      final d = build([
        med('A', times: ['08:00']),
      ]);
      expect(d.entries.single.at, DateTime(2026, 12, 21, 8));
      expect(d.entryAt(now), isNull);
      expect(d.entryAt(DateTime(2026, 12, 21, 0, 1))!.primary, 'A');
    });
  });

  group('empty day', () {
    test('no medicines', () {
      final d = build([]);
      expect(d.entries, isEmpty);
      expect(d.entryAt(now), isNull);
      expect(d.strings.widgetEmpty, 'No doses left today');
    });

    test('all of today\'s doses already past', () {
      final d = build([
        med('A', times: ['08:00', '11:00']),
      ]);
      expect(d.entryAt(now), isNull);
    });
  });

  group('app lock', () {
    test('off: medicine name and time', () {
      final e = build([
        med('Panadol', times: ['20:00']),
      ]).entryAt(now)!;
      expect(e.primary, 'Panadol');
      expect(e.secondary, '20:00');
    });

    test('on: time only, no medicine name anywhere', () {
      final d = build([
        med('Panadol', times: ['20:00']),
      ], locked: true);
      final e = d.entryAt(now)!;
      expect(e.primary, 'Next dose at 20:00');
      expect(e.secondary, '');
      expect(d.secondaryAt(e, DateTime(2026, 12, 20, 20, 5)), 'Due now');
      expect(d.toStorage().toString(), isNot(contains('Panadol')));
    });
  });

  group('Arabic', () {
    test('strings, separator and right-to-left flag', () {
      final d = build([
        med('بنادول', id: 1, times: ['20:00']),
        med('ميتفورمين', id: 2, times: ['20:00']),
      ], lang: 'ar');
      expect(d.entryAt(now)!.primary, 'بنادول، ميتفورمين');
      expect(d.entryAt(now)!.secondary, '20:00');
      expect(d.strings.widgetEmpty, 'لا جرعات متبقية اليوم');
      expect(d.toStorage()['rtl'], true);
      expect(d.toStorage()['sos'], 'طوارئ');
      expect(d.toStorage()['due'], 'حان موعدها');
    });

    test('locked line uses Western digits', () {
      final d = build(
        [
          med('بنادول', times: ['08:05']),
        ],
        lang: 'ar',
        locked: true,
        at: DateTime(2026, 12, 20, 7),
      );
      expect(
        d.entryAt(DateTime(2026, 12, 20, 7))!.primary,
        'الجرعة التالية الساعة 08:05',
      );
    });
  });

  group('storage', () {
    test('doses are JSON with epoch millis; update times cover midnight', () {
      final d = build([
        med('A', times: ['20:00']),
      ]);
      final s = d.toStorage();
      final doses = jsonDecode(s['doses'] as String) as List;
      expect(
        doses.first['at'],
        DateTime(2026, 12, 20, 20).millisecondsSinceEpoch,
      );
      expect(s['valid_until'], DateTime(2026, 12, 22).millisecondsSinceEpoch);
      expect(s['rtl'], false);
      expect(s['due'], 'Due now');
      expect(d.updateTimes(now), [
        DateTime(2026, 12, 20, 20),
        DateTime(2026, 12, 20, 21),
        DateTime(2026, 12, 21),
        DateTime(2026, 12, 21, 20),
        DateTime(2026, 12, 21, 21),
        DateTime(2026, 12, 22),
      ]);
    });
  });
}
