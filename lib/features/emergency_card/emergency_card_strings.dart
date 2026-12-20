import 'package:flutter/widgets.dart';

/// Strings for the emergency card and the phone setup steps (ar and en).
class EmergencyCardStrings {
  const EmergencyCardStrings(this.ar);
  final bool ar;
  factory EmergencyCardStrings.of(BuildContext c) =>
      EmergencyCardStrings(Localizations.localeOf(c).languageCode == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  // Page
  String get title => _t('Emergency card', 'بطاقة الطوارئ');
  String get moreRow => _t('Emergency card', 'بطاقة الطوارئ');
  String get moreRowHint =>
      _t('For your lock screen', 'لشاشة القفل');
  String get intro => _t(
      'Save this card as your lock screen wallpaper. Anyone helping you can read it without unlocking your phone.',
      'اجعل هذه البطاقة خلفية لشاشة القفل، ليقرأها من يسعفك دون فتح هاتفك.');
  String get cardLanguage => _t('Card language', 'لغة البطاقة');
  String get arabic => 'العربية';
  String get english => 'English';
  String get country => _t('Emergency numbers for', 'أرقام الطوارئ في');
  String get countryAuto => _t('This phone\'s region', 'منطقة الهاتف');
  String get countrySa => _t('Saudi Arabia', 'السعودية');
  String get countrySy => _t('Syria', 'سوريا');
  String get countryOther => _t('Other (112)', 'دولة أخرى (112)');
  String get share => _t('Share card image', 'مشاركة صورة البطاقة');
  String get shareText => _t(
      'Save this image, then set it as your lock screen wallpaper.',
      'احفظ هذه الصورة، ثم اجعلها خلفية لشاشة القفل.');
  String get shareFailed =>
      _t('Could not create the image', 'تعذر إنشاء الصورة');
  String get phoneSteps =>
      _t('Add to your phone\'s medical info', 'أضفها إلى المعلومات الطبية في هاتفك');

  // Steps page
  String get stepsTitle => _t('Medical info on your phone', 'المعلومات الطبية في هاتفك');
  String get stepsIntro => _t(
      'Your phone can show medical info and emergency contacts on the lock screen. Rescuers know where to look.',
      'يعرض هاتفك المعلومات الطبية وجهات الاتصال للطوارئ على شاشة القفل، ويعرف المسعفون مكانها.');
  String get android => 'Android';
  String get iphone => 'iPhone';
  List<String> get androidSteps => [
        _t('Open Settings.', 'افتح الإعدادات.'),
        _t('Tap Safety & emergency.', 'اضغط على الأمان والطوارئ.'),
        _t('Tap Medical information and fill in blood type, allergies and medicines.',
            'اضغط على المعلومات الطبية، وأدخل فصيلة الدم والحساسية والأدوية.'),
        _t('Go back and tap Emergency contacts to add someone to call.',
            'ارجع واضغط على جهات اتصال الطوارئ لإضافة من يُتصل به.'),
        _t('Names differ by brand. If you can\'t find it, search Settings for "medical".',
            'تختلف الأسماء حسب الشركة. إن لم تجدها فابحث في الإعدادات عن «طبية».'),
      ];
  List<String> get iosSteps => [
        _t('Open the Health app.', 'افتح تطبيق صحتي.'),
        _t('Tap your picture, then Medical ID.', 'اضغط على صورتك، ثم البطاقة الطبية.'),
        _t('Tap Edit and fill in blood type, allergies, medicines and emergency contacts.',
            'اضغط على تعديل، وأدخل فصيلة الدم والحساسية والأدوية وجهات اتصال الطوارئ.'),
        _t('Turn on Show When Locked, then tap Done.',
            'فعّل «إظهار عند القفل»، ثم اضغط تم.'),
      ];
}

/// Text printed on the card image, in the card's own language.
class CardText {
  const CardText(this.ar);
  final bool ar;
  String _t(String en, String arText) => ar ? arText : en;

  String get heading => _t('MEDICAL INFO', 'معلومات طبية');
  String get bloodType => _t('Blood type', 'فصيلة الدم');
  String get allergies => _t('Allergies', 'الحساسية');
  String get conditions => _t('Chronic conditions', 'الأمراض المزمنة');
  String get medicines => _t('Current medicines', 'الأدوية الحالية');
  String get contact => _t('Emergency contact', 'جهة الاتصال للطوارئ');
  String get none => _t('None', 'لا يوجد');
  String get unknown => _t('Unknown', 'غير معروفة');
  String call(String n) => _t('In an emergency call $n', 'في الطوارئ اتصل بـ $n');
}
