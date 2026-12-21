import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:mouid/features/home/home_page.dart';
import 'package:mouid/features/reminders/countdown.dart';
import 'package:mouid/features/reminders/reminders_strings.dart';
import 'package:mouid/l10n/l10n.dart';

void main() {
  final ar = RemindersStrings.byCode('ar');
  final en = RemindersStrings.byCode('en');

  test('reminder offsets use Arabic plural forms', () {
    expect(ar.remindOption(60), 'قبل ساعة');
    expect(ar.remindOption(120), 'قبل ساعتين');
    expect(ar.remindOption(180), 'قبل 3 ساعات');
    expect(ar.remindOption(12 * 60), 'قبل 12 ساعة');
    expect(ar.remindOption(1440), 'قبل يوم');
    expect(ar.remindOption(2 * 1440), 'قبل يومين');
    expect(ar.remindOption(3 * 1440), 'قبل 3 أيام');
    expect(ar.remindOption(11 * 1440), 'قبل 11 يوماً');
    expect(ar.remindOption(1), 'قبل دقيقة');
    expect(ar.remindOption(2), 'قبل دقيقتين');
    expect(ar.remindOption(5), 'قبل 5 دقائق');
    expect(ar.remindOption(15), 'قبل 15 دقيقة');
    expect(ar.remindOption(30), 'قبل 30 دقيقة');
  });

  test('reminder offsets in English', () {
    expect(en.remindOption(15), '15 minutes');
    expect(en.remindOption(60), '1 hour');
    expect(en.remindOption(120), '2 hours');
    expect(en.remindOption(1440), '1 day');
  });

  test('counts use plural rules and Western digits', () {
    expect(timesLeft(3, true), '3 مرات متبقية');
    expect(timesLeft(11, true), '11 مرة متبقية');
    expect(timesLeft(103, true), '103 مرات متبقية');
    expect(inDays(2, true), 'بعد يومين');
    expect(inDays(11, true), 'بعد 11 يوماً');
    expect(inDays(100, true), 'بعد 100 يوم');
    expect(
      durationLeft(const Duration(hours: 2, minutes: 13), true),
      'متبقٍ 2س 13د',
    );
  });

  test('home countdowns in Arabic use Western digits', () {
    final s = lookupAppLocalizations(const Locale('ar'));
    expect(s.homeBigCountdown(const Duration(hours: 2, minutes: 13)), '2س 13د');
    expect(
      s.homeCountdown(const Duration(hours: 2, minutes: 13)),
      'متبقٍ 2س 13د',
    );
    expect(s.homeBigCountdown(const Duration(days: 3)), '3 أيام');
    expect(s.homeCountdown(const Duration(days: 12)), 'بعد 12 يوماً');
    expect(
      RegExp('[٠-٩]').hasMatch(s.homeCountdown(const Duration(minutes: 47))),
      isFalse,
    );
  });
}
