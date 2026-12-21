import 'package:flutter/widgets.dart';

class SettingsStrings {
  const SettingsStrings._(this.ar);
  final bool ar;
  factory SettingsStrings.of(BuildContext c) =>
      SettingsStrings._(Localizations.localeOf(c).languageCode == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  String get general => _t('General', 'عام');
  String get privacy => _t('Privacy & security', 'الخصوصية والأمان');
  String get language => _t('Language', 'اللغة');
  String get langSystem => _t('System language', 'لغة النظام');
  String get langAr => 'العربية';
  String get langEn => 'English';
  String get theme => _t('Theme', 'المظهر');
  String get themeSystem => _t('Match system', 'حسب النظام');
  String get themeLight => _t('Light', 'فاتح');
  String get themeDark => _t('Dark', 'داكن');
  String get appLock => _t('App lock', 'قفل التطبيق');
  String get appLockHint => _t(
    'Ask for fingerprint, face or device PIN when the app opens',
    'يطلب البصمة أو الوجه أو رمز الجهاز عند فتح التطبيق',
  );
  String get lockReason =>
      _t('Confirm to turn on app lock', 'أكّد لتفعيل قفل التطبيق');
  String get lockFailed =>
      _t('App lock was not turned on', 'لم يتم تفعيل قفل التطبيق');
  String get doctorAi => 'Doctor.AI';
  String get dates => _t('Dates', 'التاريخ');
  String get showHijri => _t('Show Hijri dates', 'عرض التاريخ الهجري');
  String get showHijriHint => _t(
    'Umm al-Qura date beside the Gregorian date on appointments and records',
    'تاريخ أم القرى بجانب التاريخ الميلادي في المواعيد والسجلات',
  );
}
