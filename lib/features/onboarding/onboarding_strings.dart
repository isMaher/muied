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
  String get step2Title => _t('Stays on this phone', 'تبقى على هذا الهاتف');
  String get step2Body => _t(
      'Nothing is sent to a server. You decide when to share a summary with your doctor.',
      'لا يُرسل شيء إلى أي خادم. وأنت من يقرر متى يشارك ملخصاً مع طبيبك.');
  String get step3Title => _t('One last thing', 'آخر خطوة');
  String get step3Body => _t('Please confirm to continue.', 'يرجى التأكيد للمتابعة.');
  String progress(int i, int n) => _t('Step $i of $n', 'الخطوة $i من $n');
}
