import 'package:flutter/widgets.dart';

/// One question and its answer.
typedef Faq = ({String q, String a});

/// Strings for the Help page (ar and en).
class HelpStrings {
  const HelpStrings._(this.ar);
  final bool ar;
  factory HelpStrings.of(BuildContext c) =>
      HelpStrings._(Localizations.localeOf(c).languageCode == 'ar');

  String _t(String en, String arText) => ar ? arText : en;

  String get title => _t('Help', 'المساعدة');
  String get moreRow => _t('Help and questions', 'المساعدة والأسئلة');
  String get openCheck => _t('Open reminder check', 'افتح فحص التذكيرات');

  /// The first answer links to the reminder check.
  Faq get reminders => (
    q: _t('My reminders don\'t arrive', 'لا تصلني التذكيرات'),
    a: _t(
      'Open the reminder check. It shows which phone setting blocks reminders and takes you to it. Some phones stop apps to save battery, so set Muied to Unrestricted.',
      'افتح فحص التذكيرات. يعرض لك إعداد الهاتف الذي يمنع التذكيرات وينقلك إليه. بعض الهواتف توقف التطبيقات لتوفير البطارية، فاجعل مُعِدّ «غير مقيّد».',
    ),
  );

  List<Faq> get rest => [
    (
      q: _t('Where is my data?', 'أين تُحفظ بياناتي؟'),
      a: _t(
        'On this phone. Muied has no account and no server of its own. Your records, attachments, medicines and appointments stay in the app\'s private storage.',
        'على هذا الهاتف. لا يحتاج مُعِدّ إلى حساب وليس له خادم خاص به. تبقى سجلاتك ومرفقاتك وأدويتك ومواعيدك في مساحة التطبيق الخاصة.',
      ),
    ),
    (
      q: _t('How do I back up?', 'كيف أحفظ نسخة احتياطية؟'),
      a: _t(
        'In More, open Your data and tap Back up now. Choose a passphrase, then keep the file somewhere off the phone. Without the passphrase nobody can open the file, you included. Restore it from the same place.',
        'من «المزيد» افتح «بياناتك» واضغط «نسخ احتياطي الآن». اختر كلمة مرور واحفظ الملف خارج الهاتف. لا يستطيع أحد فتح الملف دون كلمة المرور، ولا أنت. وتستعيده من المكان نفسه.',
      ),
    ),
    (
      q: _t('What does Doctor.AI send?', 'ماذا يرسل Doctor.AI؟'),
      a: _t(
        'Only the questions you type. They go to the provider you set up with your own key. Your records are not sent. Don\'t type names or ID numbers. Doctor.AI does not replace a doctor.',
        'الأسئلة التي تكتبها فقط، وتُرسل إلى المزوّد الذي أعددته بمفتاحك. لا تُرسل سجلاتك. لا تكتب الأسماء أو أرقام الهوية. لا يغني Doctor.AI عن الطبيب.',
      ),
    ),
    (
      q: _t('Who do I call in an emergency?', 'بمن أتصل في الطوارئ؟'),
      a: _t(
        'In Saudi Arabia call 997 for an ambulance or 911 for the unified emergency number. In More, the SOS page has call buttons and your emergency card.',
        'في السعودية اتصل بـ 997 للإسعاف أو 911 للطوارئ الموحد. صفحة الطوارئ في «المزيد» فيها أزرار الاتصال وبطاقة الطوارئ.',
      ),
    ),
    (
      q: _t('How do I lock the app?', 'كيف أقفل التطبيق؟'),
      a: _t(
        'In More, turn on App lock. Muied then asks for your fingerprint, face or phone PIN when it opens. There is no separate password to forget.',
        'من «المزيد» فعّل «قفل التطبيق». سيطلب مُعِدّ البصمة أو الوجه أو رمز الهاتف عند فتحه. لا توجد كلمة مرور منفصلة قد تنساها.',
      ),
    ),
    (
      q: _t('How do I delete my data?', 'كيف أحذف بياناتي؟'),
      a: _t(
        'In More, open Your data and tap Delete all my data. This removes everything from this phone and can\'t be undone, so back up first if you may need it.',
        'من «المزيد» افتح «بياناتك» واضغط «حذف كل بياناتي». يُحذف كل شيء من هذا الهاتف ولا يمكن التراجع، فاحفظ نسخة احتياطية أولاً إن كنت قد تحتاجها.',
      ),
    ),
    (
      q: _t('How do I share a PDF with my doctor?', 'كيف أشارك ملف PDF مع طبيبي؟'),
      a: _t(
        'In More, tap Share with a doctor. Pick the records, then share or print the PDF. It also lists your profile and current medicines.',
        'من «المزيد» اضغط «مشاركة مع الطبيب». اختر السجلات ثم شارك الملف أو اطبعه. يتضمن الملف أيضاً ملفك الشخصي وأدويتك الحالية.',
      ),
    ),
  ];
}
