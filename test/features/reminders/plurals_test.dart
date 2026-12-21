import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/home/home_page.dart';
import 'package:mouid/features/reminders/countdown.dart';
import 'package:mouid/features/reminders/reminders_text.dart';
import 'package:mouid/l10n/l10n.dart';

void main() {
  final ar = l10nFor('ar');
  final en = l10nFor('en');

  test('reminder offsets use Arabic plural forms', () {
    expect(ar.remindersRemindOption(60), 'قبل ساعة');
    expect(ar.remindersRemindOption(120), 'قبل ساعتين');
    expect(ar.remindersRemindOption(180), 'قبل 3 ساعات');
    expect(ar.remindersRemindOption(12 * 60), 'قبل 12 ساعة');
    expect(ar.remindersRemindOption(1440), 'قبل يوم');
    expect(ar.remindersRemindOption(2 * 1440), 'قبل يومين');
    expect(ar.remindersRemindOption(3 * 1440), 'قبل 3 أيام');
    expect(ar.remindersRemindOption(11 * 1440), 'قبل 11 يوماً');
    expect(ar.remindersRemindOption(1), 'قبل دقيقة');
    expect(ar.remindersRemindOption(2), 'قبل دقيقتين');
    expect(ar.remindersRemindOption(5), 'قبل 5 دقائق');
    expect(ar.remindersRemindOption(15), 'قبل 15 دقيقة');
    expect(ar.remindersRemindOption(30), 'قبل 30 دقيقة');
  });

  test('reminder offsets in English', () {
    expect(en.remindersRemindOption(15), '15 minutes');
    expect(en.remindersRemindOption(60), '1 hour');
    expect(en.remindersRemindOption(120), '2 hours');
    expect(en.remindersRemindOption(1440), '1 day');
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

  test('due and overdue labels en/ar', () {
    expect(en.homeDueLabel(const Duration(seconds: 59)), 'Due now');
    expect(en.homeDueLabel(const Duration(minutes: 1)), 'Overdue by 1 min');
    expect(en.homeDueLabel(const Duration(minutes: 12)), 'Overdue by 12 min');
    expect(ar.homeDueLabel(Duration.zero), 'حان موعدها');
    expect(ar.homeOverdueBy(1), 'متأخرة دقيقة');
    expect(ar.homeOverdueBy(2), 'متأخرة دقيقتين');
    expect(ar.homeOverdueBy(3), 'متأخرة 3 دقائق');
    expect(ar.homeOverdueBy(12), 'متأخرة 12 دقيقة');
  });

  test('home countdowns in Arabic use Western digits', () {
    final s = l10nFor('ar');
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
