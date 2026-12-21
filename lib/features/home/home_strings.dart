import 'package:flutter/widgets.dart';

import '../../core/text/ar_plural.dart';

class HomeStrings {
  HomeStrings._(this.ar);
  final bool ar;
  factory HomeStrings.of(BuildContext c) =>
      HomeStrings.byCode(Localizations.localeOf(c).languageCode);
  factory HomeStrings.byCode(String code) => HomeStrings._(code == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  String get fallbackName => _t('Welcome', 'مرحباً');
  String get myRecords => _t('My records', 'سجلاتي');
  String get myReminders => _t('My reminders', 'تذكيراتي');
  String get showAll => _t('Show all', 'عرض الكل');
  String get addFirstRecord => _t('Add your first record', 'أضف أول سجل');
  String get addFirstReminder => _t('Add your first reminder', 'أضف أول تذكير');
  String get nextDose => _t('Next dose', 'الجرعة القادمة');
  String get appointment => _t('Appointment', 'موعد');
  String get newRecord => _t('New record', 'سجل جديد');
  String get newReminder => _t('New reminder', 'تذكير جديد');
  String get add => _t('Add', 'إضافة');
  String get sos => _t('SOS', 'طوارئ');
  String get nextUp => _t('Next up', 'التالي');
  String get taken => _t('Taken', 'تم أخذها');
  String get takenDone => _t('Taken, well done', 'تم، أحسنت');
  String get skip => _t('Skip', 'تخطي');
  String get skippedDone => _t('Skipped', 'تم التخطي');
  String get undo => _t('Undo', 'تراجع');
  String get doseTakenSnack => _t('Dose marked as taken', 'سُجّلت الجرعة');
  String get doseSkippedSnack => _t('Dose skipped', 'تم تخطي الجرعة');
  String get openAppointment => _t('Open appointment', 'فتح الموعد');
  String get viewReminders => _t('Open reminders', 'فتح التذكيرات');
  String get allClear => _t('Nothing coming up', 'لا شيء قادم');
  String get allClearHint => _t(
      'Add a medicine or an appointment and it will show here.',
      'أضف دواءً أو موعداً وسيظهر هنا.');
  String get addRecord => _t('Add record', 'إضافة سجل');
  String get medicineReminder => _t('Medicine reminder', 'تذكير بدواء');
  String get appointmentAdd => _t('Appointment', 'موعد');
  String get addRecordHint =>
      _t('A visit, lab result, scan or prescription',
          'زيارة أو نتيجة تحليل أو أشعة أو وصفة');
  String get medicineHint => _t(
      'Doses on a schedule or as needed', 'جرعات بجدول أو عند الحاجة');
  String get appointmentHint => _t(
      'A doctor visit with a reminder before it', 'زيارة طبيب مع تذكير قبلها');
  String get recordsEmpty => _t(
      'Keep visits, lab results and prescriptions together.',
      'احفظ زياراتك ونتائج التحاليل والوصفات في مكان واحد.');
  String get remindersEmpty => _t(
      'Never miss a dose or an appointment.', 'لا تفوّت جرعة أو موعداً.');
  String get yourWeek => _t('Your week', 'أسبوعك');
  String percent(int n) => _t('$n%', '$n٪');
  String weekTaken(int taken, int due) => ar
      ? 'أخذت $taken من $due ${due == 1 ? 'جرعة' : 'جرعات'} خلال 7 أيام'
      : '$taken of $due ${due == 1 ? 'dose' : 'doses'} taken in 7 days';
  String get weekNoneDue =>
      _t('No doses due yet this week', 'لا جرعات مستحقة بعد هذا الأسبوع');
  String get dosePrefix => _t('Dose', 'جرعة');
  String greeting(int hour, bool named) {
    final part = hour < 12 ? 0 : (hour < 18 ? 1 : 2);
    final en = ['Good morning', 'Good afternoon', 'Good evening'][part];
    final arT = ['صباح الخير', 'مساء الخير', 'مساء الخير'][part];
    return _t(en, arT);
  }

  /// Big countdown value without a suffix: "2h 13m", "2 days".
  String bigCountdown(Duration d) {
    if (d.isNegative) return _t('now', 'الآن');
    final days = d.inDays;
    if (days >= 1) {
      if (!ar) return days == 1 ? '1 day' : '$days days';
      return arPlural(days,
          one: 'يوم',
          two: 'يومان',
          few: '$days أيام',
          many: '$days يوماً',
          other: '$days يوم');
    }
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (ar) return '${h > 0 ? '$hس ' : ''}$mد';
    return '${h > 0 ? '${h}h ' : ''}${m}m';
  }

  String get untilDose => _t('until your next dose', 'حتى جرعتك القادمة');
  String get untilAppointment => _t('until your appointment', 'حتى موعدك');

  /// "2h 13m left" / "in 2 days", Arabic "متبقٍ 2س 13د" / "بعد يومين".
  /// Arabic keeps Western digits, matching the times next to it.
  String countdown(Duration d) {
    if (d.isNegative) return _t('now', 'الآن');
    final days = d.inDays;
    if (days >= 1) {
      if (!ar) return days == 1 ? 'in 1 day' : 'in $days days';
      return arPlural(days,
          one: 'بعد يوم',
          two: 'بعد يومين',
          few: 'بعد $days أيام',
          many: 'بعد $days يوماً',
          other: 'بعد $days يوم');
    }
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (ar) return 'متبقٍ ${h > 0 ? '$hس ' : ''}$mد';
    return '${h > 0 ? '${h}h ' : ''}${m}m left';
  }
}
