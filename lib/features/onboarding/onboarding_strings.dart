import 'package:flutter/widgets.dart';

class OnboardingStrings {
  OnboardingStrings._(this.ar);
  final bool ar;
  factory OnboardingStrings.of(BuildContext c) =>
      OnboardingStrings._(Localizations.localeOf(c).languageCode == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  String get next => _t('Next', 'التالي');
  String get back => _t('Back', 'رجوع');
  String get start => _t('Get started', 'ابدأ');
  String get step1Title => _t('Your health, in order', 'صحتك في مكان مرتب');
  String get step1Body => _t(
      'Keep records, medicine reminders and emergency details together, and be ready for every visit.',
      'احفظ سجلاتك وتذكيرات أدويتك ومعلومات الطوارئ معاً، واستعد لكل زيارة.');
  String get step2Title =>
      _t('Your records stay on this phone', 'سجلاتك تبقى على هذا الهاتف');
  String get step2Body => _t(
      'Your records are not sent to any server. If you turn on Doctor.AI, the questions you type go to the AI service you choose (OpenRouter by default).',
      'لا تُرسل سجلاتك إلى أي خادم. وإذا شغّلت Doctor.AI تُرسل الأسئلة التي تكتبها إلى خدمة الذكاء الاصطناعي التي تختارها (OpenRouter افتراضياً).');
  String get step3Title => _t('One last thing', 'آخر خطوة');
  String get step3Body => _t('Please confirm to continue.', 'يرجى التأكيد للمتابعة.');
  String get firstMedicineTitle =>
      _t('Never miss a dose', 'لا تفوّتك أي جرعة');
  String get firstMedicineBody => _t(
      'Add a medicine and get a reminder when it is time to take it.',
      'أضف دواءً لتصلك تذكرة في موعد كل جرعة.');
  String get addFirstMedicine =>
      _t('Add your first medicine', 'أضف دواءك الأول');
  String get later => _t('Later', 'لاحقاً');
  String progress(int i, int n) => _t('Step $i of $n', 'الخطوة $i من $n');
}
