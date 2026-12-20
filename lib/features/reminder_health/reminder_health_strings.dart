import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Strings for the reminder check (ar and en).
class ReminderHealthStrings {
  const ReminderHealthStrings._(this.ar);
  final bool ar;
  factory ReminderHealthStrings.of(BuildContext c) =>
      ReminderHealthStrings._(Localizations.localeOf(c).languageCode == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  String get title => _t('Reminder check', 'فحص التذكيرات');
  String get intro => _t(
    'Phone settings can stop reminders. Fix anything marked ✗, then send a test.',
    'قد تمنع إعدادات الهاتف التذكيرات. أصلح أي بند عليه ✗ ثم أرسل تذكيراً تجريبياً.',
  );
  String get allGood => _t('Reminders are set up', 'التذكيرات جاهزة');
  String problems(int n) => ar
      ? switch (n) {
          1 => 'بند واحد يحتاج إصلاحاً',
          2 => 'بندان يحتاجان إصلاحاً',
          _ => '$n بنود تحتاج إصلاحاً',
        }
      : (n == 1 ? '1 thing to fix' : '$n things to fix');

  String get notifications => _t('Notifications', 'الإشعارات');
  String get notificationsOk => _t('Allowed', 'مسموحة');
  String get notificationsBad =>
      _t('Off. Tap to allow them.', 'متوقفة. اضغط للسماح بها.');

  String get exactAlarms => _t('Alarms on time', 'المنبهات في وقتها');
  String get exactAlarmsOk => _t('Allowed', 'مسموحة');
  String get exactAlarmsBad => _t(
    'Off, so reminders can come late. Tap to allow.',
    'متوقفة، فقد تتأخر التذكيرات. اضغط للسماح.',
  );

  String get battery => _t('Battery saving', 'توفير البطارية');
  String get batteryOk => _t('Not limited', 'غير مقيّد');
  String get batteryBad => _t(
    'Your phone may stop reminders to save battery. Tap, open Battery, and choose Unrestricted.',
    'قد يوقف هاتفك التذكيرات لتوفير البطارية. اضغط، وافتح «البطارية»، واختر «غير مقيّد».',
  );

  String get nextReminder => _t('Next reminder', 'التذكير التالي');
  String get noneScheduled =>
      _t('No reminders scheduled', 'لا توجد تذكيرات مجدولة');
  String scheduledCount(int n) =>
      ar ? 'التذكيرات المجدولة: $n' : '$n scheduled';
  String nextAt(DateTime at, DateTime now) {
    final locale = ar ? 'ar' : 'en';
    final time = DateFormat.jm(locale).format(at);
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return _t('Today, $time', 'اليوم، $time');
    if (diff == 1) return _t('Tomorrow, $time', 'غداً، $time');
    final date = DateFormat.MMMEd(locale).format(at);
    return ar ? '$date، $time' : '$date, $time';
  }

  String get ok => _t('OK', 'سليم');
  String get needsFix => _t('Needs fixing', 'يحتاج إصلاحاً');

  String get sendTest => _t('Send test reminder', 'أرسل تذكيراً تجريبياً');
  String get testSent => _t(
    'A test reminder will arrive in about 10 seconds. You can lock the screen.',
    'سيصلك تذكير تجريبي خلال 10 ثوانٍ تقريباً. يمكنك قفل الشاشة.',
  );
  String get testFailed =>
      _t('Could not send the test reminder', 'تعذر إرسال التذكير التجريبي');
  String get testTitle => _t('Muied test reminder', 'تذكير تجريبي من مُعِدّ');
  String get testBody => _t('Reminders work on this phone.',
      'التذكيرات تعمل على هذا الهاتف.');

  String get help => _t('Help and questions', 'المساعدة والأسئلة');
  String get helpHint =>
      _t('Answers to common questions', 'إجابات الأسئلة الشائعة');
}
