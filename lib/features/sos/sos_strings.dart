import 'package:flutter/widgets.dart';

class SosStrings {
  SosStrings._(this.ar);
  final bool ar;
  factory SosStrings.of(BuildContext c) =>
      SosStrings._(Localizations.localeOf(c).languageCode == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  String get title => _t('SOS', 'طوارئ');
  String get tapToCall => _t('Tap a number to call', 'اضغط على الرقم للاتصال');
  String get emergencyCard => _t('Emergency card', 'بطاقة الطوارئ');
  String get bloodType => _t('Blood type', 'فصيلة الدم');
  String get bloodUnknown => _t('Unknown', 'غير معروفة');
  String get allergies => _t('Allergies', 'الحساسية');
  String get conditions => _t('Chronic conditions', 'الأمراض المزمنة');
  String get medicines => _t('Current medicines', 'الأدوية الحالية');
  String get contact => _t('Emergency contact', 'جهة الاتصال للطوارئ');
  String get none => _t('None', 'لا يوجد');
  String get callContact => _t('Call contact', 'اتصل بجهة الطوارئ');
  String get callFailed => _t('Could not start the call', 'تعذر بدء الاتصال');

  /// Wraps [s] in a left-to-right isolate (LRI ... PDI) so phone numbers
  /// such as "+966 5x" keep their order inside Arabic text.
  static String ltr(String s) => s.isEmpty ? s : '\u2066$s\u2069';

  /// Numbers and labels as fixed by the product spec.
  List<(String, String)> get numbers => [
        ('997', _t('Ambulance', 'الإسعاف')),
        ('998', _t('Civil Defense', 'الدفاع المدني')),
        ('999', _t('Police', 'الشرطة')),
        ('911', _t('Unified emergency', 'الطوارئ الموحد')),
      ];
}
