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
