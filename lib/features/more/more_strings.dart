import 'package:flutter/widgets.dart';

/// Strings for the More page and the Profile redesign (ar and en).
class MoreStrings {
  const MoreStrings._(this.ar);
  final bool ar;
  factory MoreStrings.of(BuildContext c) =>
      MoreStrings._(Localizations.localeOf(c).languageCode == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  String get health => _t('Health', 'الصحة');
  String get safety => _t('Safety', 'الأمان');
  String get app => _t('App', 'التطبيق');
  String get appLock => _t('App lock', 'قفل التطبيق');
  String get on => _t('On', 'مفعّل');
  String get off => _t('Off', 'متوقف');
  String get aiSettings => _t('Doctor.AI settings', 'إعدادات Doctor.AI');
  String get language => _t('Language', 'اللغة');
  String get theme => _t('Theme', 'المظهر');
  String get setUpProfile => _t('Set up your profile', 'أكمل ملفك الشخصي');
  String get setUpProfileHint => _t(
      'Name, blood type and allergies for your emergency card',
      'الاسم وفصيلة الدم والحساسية لبطاقة الطوارئ');
  String get age => _t('Age', 'العمر');
  String get bloodType => _t('Blood type', 'فصيلة الدم');
  String get allergies => _t('Allergies', 'الحساسية');
  String get dash => '-';

  // Profile
  String get cancel => _t('Cancel', 'إلغاء');
  String get basics => _t('Basics', 'المعلومات الأساسية');
  String get body => _t('Body', 'الجسم');
  String get medical => _t('Medical', 'المعلومات الطبية');
  String get emergency => _t('Emergency contact', 'جهة الاتصال للطوارئ');
  String get addAllergy => _t('Add allergy', 'أضف حساسية');
  String get addCondition => _t('Add condition', 'أضف مرضاً');
  String get typeAndAdd =>
      _t('Type, then tap Add', 'اكتب ثم اضغط إضافة');
  String get add => _t('Add', 'إضافة');
  String get noneYet => _t('None added', 'لم تُضف أي عناصر');
  String get saveFailed => _t('Could not save', 'تعذر الحفظ');

  String allergyCount(int n) {
    if (!ar) return n == 0 ? 'None' : '$n';
    return n == 0 ? 'لا يوجد' : '$n';
  }

  String years(int n) => _t('$n', '$n');
}

/// Splits a stored list ("a, b" or "أ، ب") into trimmed items.
List<String> splitItems(String raw) => raw
    .split(RegExp(r'[,،;؛\n]'))
    .map((e) => e.trim())
    .where((e) => e.isNotEmpty)
    .toList();
