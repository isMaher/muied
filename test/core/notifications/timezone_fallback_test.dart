import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/core/notifications/timezone_fallback.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  final at = DateTime.utc(2026, 7, 1, 12);

  Duration offsetOf(tz.Location l) =>
      l.timeZone(at.millisecondsSinceEpoch).offset;

  test('UTC+3 picks Asia/Riyadh', () {
    expect(
      locationForOffset(const Duration(hours: 3), at: at).name,
      'Asia/Riyadh',
    );
  });

  test('a whole-hour offset picks a fixed zone with that offset', () {
    final l = locationForOffset(const Duration(hours: -5), at: at);
    expect(offsetOf(l), const Duration(hours: -5));
    final m = locationForOffset(const Duration(hours: 4), at: at);
    expect(offsetOf(m), const Duration(hours: 4));
  });

  test('a half-hour offset finds a matching zone', () {
    final l = locationForOffset(const Duration(hours: 5, minutes: 30), at: at);
    expect(offsetOf(l), const Duration(hours: 5, minutes: 30));
  });

  test('an offset no zone uses falls back to UTC', () {
    expect(
      offsetOf(locationForOffset(const Duration(minutes: 7), at: at)),
      Duration.zero,
    );
  });

  test('a 07:00 dose in Riyadh fallback is 04:00 UTC', () {
    final riyadh = locationForOffset(const Duration(hours: 3), at: at);
    final t = tz.TZDateTime(riyadh, 2026, 7, 1, 7);
    expect(t.toUtc(), DateTime.utc(2026, 7, 1, 4));
  });
}
