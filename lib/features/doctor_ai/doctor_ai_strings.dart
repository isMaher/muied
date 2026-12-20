import 'package:flutter/widgets.dart';

class DoctorAiStrings {
  DoctorAiStrings(this._ar);
  final bool _ar;

  static DoctorAiStrings of(BuildContext context) =>
      DoctorAiStrings(Localizations.localeOf(context).languageCode == 'ar');

  String _t(String en, String ar) => _ar ? ar : en;

  String get title => 'Doctor.AI';
  String get disclaimer => _t(
      'Doctor.AI is not a doctor. It can be wrong. For emergencies call 997.',
      'Doctor.AI ليس طبيباً وقد يخطئ. في الحالات الطارئة اتصل على 997.');
  String get inputHint => _t('Ask a health question', 'اكتب سؤالك الصحي');
  String get send => _t('Send', 'إرسال');
  String get clearChat => _t('Clear chat', 'مسح المحادثة');
  String get emptyChat => _t('Ask me a health question.', 'اسألني عن أي موضوع صحي.');
  String get sosBanner => _t('This may be an emergency. Call 997 now.',
      'قد تكون حالة طارئة. اتصل على 997 الآن.');
  String get openSos => _t('Open SOS', 'فتح الطوارئ');
  String get thinking => _t('Thinking…', 'جارٍ التفكير…');
  String get errorMessage => _t(
      'Could not reach Doctor.AI. Check the endpoint and try again.',
      'تعذر الوصول إلى Doctor.AI. تحقق من العنوان وحاول مرة أخرى.');
  String get retry => _t('Retry', 'إعادة المحاولة');
  String get notConfigured => _t(
      'Doctor.AI is not set up yet. Add an endpoint first.',
      'لم يتم إعداد Doctor.AI بعد. أضف العنوان أولاً.');
  String get setupTitle => _t('Set up Doctor.AI', 'إعداد Doctor.AI');
  String get setupBody => _t(
      'Doctor.AI runs on a model you host. Install Ollama, run '
          '`ollama pull medgemma`, then enter its address. From the Android '
          'emulator use http://10.0.2.2:11434.',
      'يعمل Doctor.AI على نموذج تستضيفه بنفسك. ثبّت Ollama ونفّذ '
          '`ollama pull medgemma` ثم أدخل عنوانه. من المحاكي استخدم '
          'http://10.0.2.2:11434.');
  String get endpoint => _t('Endpoint', 'العنوان');
  String get model => _t('Model', 'النموذج');
  String get save => _t('Save', 'حفظ');
  String get testConnection => _t('Test connection', 'اختبار الاتصال');
  String get connectionOk => _t('Connected', 'تم الاتصال');
  String get connectionFailed => _t('Connection failed', 'فشل الاتصال');
  String get saved => _t('Saved', 'تم الحفظ');
}
