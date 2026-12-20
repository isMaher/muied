import 'package:flutter/widgets.dart';

/// Strings for Send feedback and the GitHub star prompt (ar and en).
class FeedbackStrings {
  const FeedbackStrings._(this.ar);
  final bool ar;
  factory FeedbackStrings.of(BuildContext c) =>
      FeedbackStrings.forLanguage(Localizations.localeOf(c).languageCode);
  factory FeedbackStrings.forLanguage(String lang) =>
      FeedbackStrings._(lang == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  // Send feedback
  String get title => _t('Send feedback', 'أرسل ملاحظاتك');
  String get intro => _t(
    'Found a problem or have an idea? Tell us. The details below go with your message.',
    'هل واجهت مشكلة أو لديك فكرة؟ أخبرنا. تُرسل التفاصيل التالية مع رسالتك.',
  );
  String get whatWeSend => _t('What gets sent', 'ما يُرسل');
  String get noHealthData => _t(
    'No medicines, records or profile details are included.',
    'لا تُرفق أي أدوية أو سجلات أو بيانات من ملفك الشخصي.',
  );
  String get email => _t('Email', 'البريد الإلكتروني');
  String get githubIssue => _t('Open a GitHub issue', 'افتح بلاغاً في GitHub');
  String get githubHint => _t(
    'Needs a GitHub account. Issues are public, so leave out anything personal.',
    'يتطلب حساباً في GitHub. البلاغات عامة، فلا تكتب فيها شيئاً شخصياً.',
  );
  String get attachLog => _t('Attach error log', 'أرفق سجل الأخطاء');
  String get attachLogHint => _t(
    'Technical errors only, no health data. Opens the share sheet.',
    'أخطاء تقنية فقط دون بيانات صحية. تُفتح قائمة المشاركة.',
  );
  String get noLog => _t('No errors logged yet', 'لا توجد أخطاء مسجلة بعد');
  String get openFailed => _t('Could not open the link', 'تعذر فتح الرابط');
  String get loading =>
      _t('Reading device details…', 'جارٍ قراءة تفاصيل الجهاز…');

  /// Placeholder at the top of the message body.
  String get bodyPrompt => _t('Write your message here:', 'اكتب رسالتك هنا:');

  /// Shown in a shared message when the email app cannot take the address.
  String sendTo(String address) =>
      _t('Send to: $address', 'أرسلها إلى: $address');

  // Star prompt
  String get starTitle => _t('Enjoying Muied?', 'هل يعجبك مُعِدّ؟');
  String get starBody => _t(
    'Muied is free and has no ads. A star on GitHub helps others find it.',
    'مُعِدّ مجاني وبلا إعلانات. نجمة على GitHub تساعد غيرك على الوصول إليه.',
  );
  String get starAction => _t('Star on GitHub', 'أضف نجمة على GitHub');
  String get notNow => _t('Not now', 'ليس الآن');
}
