import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/time/hijri.dart';

void main() {
  // Umm al-Qura reference: Apple Foundation's .islamicUmmAlQura calendar
  // (ICU table), cross-checked with the Saudi dates for 1 Ramadan 1447
  // (18 Feb 2026), Eid al-Fitr (20 Mar 2026) and Eid al-Adha (27 May 2026).
  const table = <(String, int, int, int)>[
    ('2025-06-26', 1447, 1, 1),
    ('2025-08-24', 1447, 3, 1),
    ('2025-11-22', 1447, 6, 1),
    ('2026-02-18', 1447, 9, 1),
    ('2026-03-20', 1447, 10, 1),
    ('2026-05-18', 1447, 12, 1),
    ('2026-05-27', 1447, 12, 10),
    ('2026-06-16', 1448, 1, 1),
    ('2026-08-14', 1448, 3, 1),
    ('2026-11-11', 1448, 6, 1),
    ('2026-12-15', 1448, 7, 6),
    ('2027-02-08', 1448, 9, 1),
    ('2027-03-09', 1448, 10, 1),
    ('2027-05-07', 1448, 12, 1),
    ('2027-06-06', 1449, 1, 1),
    ('2027-08-03', 1449, 3, 1),
    ('2027-10-31', 1449, 6, 1),
    ('2028-01-28', 1449, 9, 1),
    ('2028-02-26', 1449, 10, 1),
    ('2028-04-26', 1449, 12, 1),
    ('2028-05-25', 1450, 1, 1),
    ('2028-07-23', 1450, 3, 1),
    ('2028-10-19', 1450, 6, 1),
    ('2028-12-31', 1450, 8, 15),
    ('2029-01-16', 1450, 9, 1),
    ('2029-02-14', 1450, 10, 1),
    ('2029-04-15', 1450, 12, 1),
  ];

  group('Umm al-Qura conversion', () {
    for (final (g, y, m, d) in table) {
      test('$g = $d/$m/$y', () {
        final h = toHijri(DateTime.parse(g));
        expect((h.year, h.month, h.day), (y, m, d));
      });
    }

    test('ignores the time of day', () {
      expect(toHijri(DateTime(2026, 12, 15, 23, 59)), (
        year: 1448,
        month: 7,
        day: 6,
      ));
    });
  });

  group('formatHijri', () {
    final d = DateTime(2026, 12, 15, 9, 30);

    test('Arabic uses Western digits and هـ', () {
      expect(formatHijri(d, ar: true), '6 رجب 1448 هـ');
      expect(formatHijri(d, ar: true), isNot(contains(RegExp('[٠-٩]'))));
    });

    test('English', () {
      expect(formatHijri(d, ar: false), '6 Rajab 1448 AH');
      expect(
        formatHijri(DateTime(2026, 5, 27), ar: false),
        '10 Dhu al-Hijjah 1447 AH',
      );
    });

    test('short form drops the year', () {
      expect(formatHijri(d, ar: true, withYear: false), '6 رجب');
      expect(formatHijri(d, ar: false, withYear: false), '6 Rajab');
    });

    test('withHijri puts Hijri before Gregorian only when on', () {
      expect(
        withHijri('Dec 15, 2026', d, ar: false, show: true),
        '6 Rajab 1448 AH · Dec 15, 2026',
      );
      expect(
        withHijri('15 ديسمبر 2026', d, ar: true, show: true),
        '6 رجب 1448 هـ · 15 ديسمبر 2026',
      );
      expect(
        withHijri('Dec 15, 2026', d, ar: false, show: false),
        'Dec 15, 2026',
      );
    });
  });

  group('hijriOn', () {
    test('defaults by language', () {
      expect(hijriOn(null, 'ar'), isTrue);
      expect(hijriOn(null, 'en'), isFalse);
    });

    test('saved choice wins', () {
      expect(hijriOn(false, 'ar'), isFalse);
      expect(hijriOn(true, 'en'), isTrue);
    });
  });
}
