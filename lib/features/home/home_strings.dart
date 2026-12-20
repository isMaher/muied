import 'package:flutter/widgets.dart';

class HomeStrings {
  HomeStrings._(this.ar);
  final bool ar;
  factory HomeStrings.of(BuildContext c) =>
      HomeStrings._(Localizations.localeOf(c).languageCode == 'ar');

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
  String get viewReminders => _t('Open reminders', 'فتح التذكيرات');
  String get allClear => _t('Nothing coming up', 'لا شيء قادم');
  String get allClearHint => _t(
      'Add a medicine or an appointment and it will show here.',
      'أضف دواءً أو موعداً وسيظهر هنا.');
  String get addRecord => _t('Add record', 'إضافة سجل');
  String get medicineReminder => _t('Medicine reminder', 'تذكير دواء');
  String get appointmentAdd => _t('Appointment', 'موعد');
  String get addRecordHint =>
      _t('Visits, labs, prescriptions', 'زيارات وتحاليل ووصفات');
  String get medicineHint => _t('Daily doses', 'جرعات يومية');
  String get appointmentHint => _t('One-off visit', 'زيارة واحدة');
  String get recordsEmpty => _t(
      'Keep visits, lab results and prescriptions together.',
      'احفظ زياراتك ونتائج التحاليل والوصفات في مكان واحد.');
  String get remindersEmpty => _t(
      'Never miss a dose or an appointment.', 'لا تفوّت جرعة أو موعداً.');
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
      if (days == 1) return 'يوم';
      if (days == 2) return 'يومان';
      return days <= 10 ? '${_n(days)} أيام' : '${_n(days)} يوماً';
    }
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (ar) return '${h > 0 ? '${_n(h)}س ' : ''}${_n(m)}د';
    return '${h > 0 ? '${h}h ' : ''}${m}m';
  }

  String get untilDose => _t('until your next dose', 'حتى جرعتك القادمة');
  String get untilAppointment => _t('until your appointment', 'حتى موعدك');

  static const _arDigits = '٠١٢٣٤٥٦٧٨٩';
  String _n(int v) => ar
      ? v.toString().split('').map((c) => _arDigits[int.parse(c)]).join()
      : v.toString();

  /// "2h 13m left" / "in 2 days", Arabic "متبقٍ ٢س ١٣د" / "بعد يومين".
  String countdown(Duration d) {
    if (d.isNegative) return _t('now', 'الآن');
    final days = d.inDays;
    if (days >= 1) {
      if (!ar) return days == 1 ? 'in 1 day' : 'in $days days';
      if (days == 1) return 'بعد يوم';
      if (days == 2) return 'بعد يومين';
      return days <= 10 ? 'بعد ${_n(days)} أيام' : 'بعد ${_n(days)} يوماً';
    }
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (ar) return 'متبقٍ ${h > 0 ? '${_n(h)}س ' : ''}${_n(m)}د';
    return '${h > 0 ? '${h}h ' : ''}${m}m left';
  }
}
