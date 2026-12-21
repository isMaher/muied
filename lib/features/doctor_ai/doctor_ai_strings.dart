import 'package:flutter/widgets.dart';

class DoctorAiStrings {
  DoctorAiStrings(this._ar);
  final bool _ar;

  static DoctorAiStrings of(BuildContext context) =>
      DoctorAiStrings(Localizations.localeOf(context).languageCode == 'ar');

  String _t(String en, String ar) => _ar ? ar : en;

  String get title => 'Doctor.AI';

  /// Page header title: «المساعد» in Arabic, with [title] under it.
  String get headerTitle => _t(title, 'المساعد');
  String? get headerSubtitle => _ar ? title : null;

  // Consent sheet, shown once before the first question goes to a hosted
  // service.
  String get consentTitle =>
      _t('Before you ask Doctor.AI', 'قبل أن تسأل Doctor.AI');
  String consentWhere(String service, {required bool us}) => us
      ? _t(
          'The questions you type go to $service (servers in the US) and to '
              'the AI model provider it picks.',
          'تُرسل الأسئلة التي تكتبها إلى $service (خوادمها في الولايات المتحدة) '
              'وإلى مزوّد النموذج الذي يختاره.',
        )
      : _t(
          'The questions you type go to $service and to the AI model behind '
              'it.',
          'تُرسل الأسئلة التي تكتبها إلى $service وإلى النموذج الذي يعمل عليه.',
        );
  String get consentFreeModels => _t(
    'Some free models may keep what you send.',
    'قد تحتفظ بعض النماذج المجانية بما ترسله.',
  );
  String get consentRecords =>
      _t('Your records are never sent.', 'لا تُرسل سجلاتك أبداً.');
  String get consentNoIds => _t(
    "Don't type names, ID numbers or phone numbers.",
    'لا تكتب أسماء أو أرقام هوية أو أرقام هواتف.',
  );
  String get consentNotDoctor => _t(
    'Doctor.AI is not a doctor. In an emergency, call 997.',
    'Doctor.AI ليس طبيباً. في الحالات الطارئة اتصل على 997.',
  );
  String get privacyPolicy => _t('Privacy policy', 'سياسة الخصوصية');
  String get agree => _t('I agree', 'أوافق');
  String get notNow => _t('Not now', 'ليس الآن');
  String get consentSetting =>
      _t('Consent for Doctor.AI', 'موافقتك على Doctor.AI');
  String consentGiven(DateTime at) {
    final d =
        '${at.year}-${at.month.toString().padLeft(2, '0')}-'
        '${at.day.toString().padLeft(2, '0')}';
    return _t(
      'Given on $d. Turn off to withdraw consent.',
      'أعطيتها في $d. أوقفها لسحب الموافقة.',
    );
  }

  String get consentNotGiven => _t(
    'Not given. Doctor.AI asks before your first question.',
    'لم تُعطَ بعد. يسألك Doctor.AI قبل أول سؤال.',
  );
  String get consentWithdrawn => _t('Consent withdrawn', 'تم سحب الموافقة');
  String get disclaimer => _t(
    'Doctor.AI is not a doctor. It can be wrong. For emergencies call 997.',
    'Doctor.AI ليس طبيباً وقد يخطئ. في الحالات الطارئة اتصل على 997.',
  );
  String get inputHint => _t('Ask a health question', 'اكتب سؤالك الصحي');
  String get send => _t('Send', 'إرسال');
  String get clearChat => _t('Clear chat', 'مسح المحادثة');
  String get emptyChat =>
      _t('Ask me a health question.', 'اسألني عن أي موضوع صحي.');
  String get sosBanner => _t(
    'This may be an emergency. Call 997 now.',
    'قد تكون حالة طارئة. اتصل على 997 الآن.',
  );
  // TODO(owner): confirm a verified Saudi mental-health support line before
  // adding a number here. Until then, point only to 997.
  String get selfHarmBanner => _t(
    "You don't have to go through this alone. Talk to someone you trust now. "
        'If you might hurt yourself, call 997.',
    'لست وحدك في هذا. تحدّث الآن مع شخص تثق به. '
        'وإن كنت قد تؤذي نفسك فاتصل على 997.',
  );
  String get openSos => _t('Open SOS', 'فتح الطوارئ');
  String get call997 => _t('Call 997', 'اتصل 997');
  String get callFailed => _t('Could not start the call', 'تعذر بدء الاتصال');
  String get starterTitle => _t('How can I help?', 'كيف أساعدك؟');
  List<String> get starters => _ar
      ? const [
          'ماذا يقيس تحليل الدم الشامل (CBC)؟',
          'الآثار الجانبية للدواء',
          'جهّز أسئلة لطبيبي',
          'نصائح لنوم أفضل',
        ]
      : const [
          'What does a CBC test measure?',
          'Side effects of a medicine',
          'Prepare questions for my doctor',
          'Tips for better sleep',
        ];
  String get setupSubtitle => _t(
    'Three quick steps, about two minutes.',
    'ثلاث خطوات سريعة، نحو دقيقتين.',
  );
  String get setupStep1 => _t(
    'Create a free account at openrouter.ai.',
    'أنشئ حساباً مجانياً على openrouter.ai.',
  );
  String get setupStep2 => _t(
    'Create a key at openrouter.ai/keys.',
    'أنشئ مفتاحاً من openrouter.ai/keys.',
  );
  String get setupStep3 => _t('Paste it below.', 'الصقه في الحقل أدناه.');
  String get privacyLine => _t(
    'Your questions are sent to the AI service you choose. Your records are not sent.',
    'تُرسل أسئلتك إلى خدمة الذكاء الاصطناعي التي تختارها. لا تُرسل سجلاتك.',
  );
  String get apiKey => _t('Access key', 'مفتاح الوصول');
  String get showKey => _t('Show key', 'إظهار المفتاح');
  String get hideKey => _t('Hide key', 'إخفاء المفتاح');
  String get removeKey => _t('Remove key', 'حذف المفتاح');
  String get keyRemoved => _t('Key removed', 'تم حذف المفتاح');
  String get advanced => _t('Advanced', 'خيارات متقدمة');
  String get advancedHint => _t(
    'Use any OpenAI-compatible server. For Ollama on your computer, use '
        'http://10.0.2.2:11434 from the Android emulator.',
    'يمكنك استخدام أي خادم متوافق مع OpenAI. لـ Ollama على حاسوبك استخدم '
        'http://10.0.2.2:11434 من المحاكي.',
  );
  String get invalidKey =>
      _t(
    'Access key is missing or invalid',
    'مفتاح الوصول غير موجود أو غير صالح',
  );
  String get rateLimited => _t(
    'Free limit reached, try again later',
    'تم بلوغ الحد المجاني، حاول لاحقاً',
  );
  String get timedOut => _t(
    'Doctor.AI took too long to answer. Try again in a moment.',
    'تأخر Doctor.AI في الرد. حاول مرة أخرى بعد قليل.',
  );
  String get emptyAnswer => _t(
    'Doctor.AI sent no answer. Try again.',
    'لم يصل رد من Doctor.AI. حاول مرة أخرى.',
  );
  String errorFor(String? detail) => switch (detail) {
    'API key is missing or invalid' => invalidKey,
    'Free limit reached, try again later' => rateLimited,
    'Doctor.AI took too long to answer' => timedOut,
    'Doctor.AI sent no answer' => emptyAnswer,
    _ => errorMessage,
  };
  String get thinking => _t('Thinking…', 'جارٍ التفكير…');
  String get answering => _t('Doctor.AI is answering…', 'Doctor.AI يكتب الرد…');
  String get stop => _t('Stop', 'إيقاف');
  String get stopped => _t('Stopped', 'تم الإيقاف');
  String get errorMessage => _t(
    "Doctor.AI isn't answering. Check your internet and try again.",
    'لا يرد Doctor.AI. تحقق من اتصالك بالإنترنت وحاول مرة أخرى.',
  );
  String get retry => _t('Try again', 'حاول مرة أخرى');
  String get notConfigured => _t(
    'Doctor.AI is not set up yet. Add your access key first.',
    'لم يتم إعداد Doctor.AI بعد. أضف مفتاح الوصول أولاً.',
  );
  String get setupTitle => _t('Set up Doctor.AI', 'إعداد Doctor.AI');
  String get setupBody => _t(
    'Doctor.AI uses free models from OpenRouter. Paste your own access key to start.',
    'يستخدم Doctor.AI نماذج OpenRouter المجانية. الصق مفتاح الوصول الخاص بك للبدء.',
  );
  String get endpoint => _t('Server address', 'عنوان الخادم');
  String get model => _t('Model', 'النموذج');
  String get save => _t('Save', 'حفظ');
  String get testConnection => _t('Test connection', 'اختبار الاتصال');
  String get connectionOk => _t('Connected', 'تم الاتصال');
  String get connectionFailed => _t('Connection failed', 'فشل الاتصال');
  String get saved => _t('Saved', 'تم الحفظ');
}
